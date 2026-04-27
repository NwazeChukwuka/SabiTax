import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  let requestBody: Record<string, unknown> = {};
  try {
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const body = await req.json().catch(() => ({}));
    requestBody = body ?? {};
    const requestedOrgId = body?.org_id?.toString();
    const runMode = body?.run_mode?.toString() ?? 'manual';
    const cronSecret = req.headers.get('x-cron-secret')?.toString();
    const expectedCronSecret = Deno.env.get('FILING_AUTOMATION_CRON_SECRET') ?? '';
    const isScheduled = runMode === 'scheduled' && expectedCronSecret.isNotEmpty;

    let actorUserId: string | null = null;
    if (isScheduled && cronSecret === expectedCronSecret) {
      actorUserId = null;
    } else {
      const jwt = req.headers.get('Authorization')?.replace('Bearer ', '') ?? '';
      const supabaseUser = createClient(
        Deno.env.get('SUPABASE_URL')!,
        Deno.env.get('SUPABASE_ANON_KEY')!,
        { global: { headers: { Authorization: `Bearer ${jwt}` } } },
      );
      const authRes = await supabaseUser.auth.getUser();
      actorUserId = authRes.data.user?.id ?? null;
      if (!actorUserId) {
        return new Response(JSON.stringify({ ok: false, error: 'Unauthorized' }), {
          status: 401,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        });
      }
    }

    let orgId = requestedOrgId;
    if (!orgId && actorUserId) {
      const profileRes = await supabaseAdmin
        .from('profiles')
        .select('org_id')
        .eq('id', actorUserId)
        .limit(1);
      orgId = profileRes.data?.[0]?.org_id?.toString();
    }
    if (!orgId) throw new Error('No organization found.');

    const liabilitiesRes = await supabaseAdmin
      .from('tax_liabilities')
      .select('id, due_date, status, escalation_level')
      .eq('org_id', orgId);
    const liabilities = liabilitiesRes.data ?? [];

    const now = new Date();
    const today = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
    const todayIso = today.toISOString().split('T')[0];
    let remindersCreated = 0;
    let escalationsChanged = 0;

    for (const item of liabilities) {
      const liabilityId = item.id?.toString();
      const dueRaw = item.due_date?.toString();
      const status = item.status?.toString() ?? '';
      const escalationLevel = item.escalation_level?.toString() ?? 'normal';
      if (!liabilityId || !dueRaw || status === 'paid' || status === 'submitted' || status === 'acknowledged') {
        continue;
      }
      const due = new Date(`${dueRaw}T00:00:00.000Z`);
      const daysUntilDue = Math.round((due.getTime() - today.getTime()) / (1000 * 60 * 60 * 24));

      let nextEscalation = 'normal';
      if (daysUntilDue <= 3) nextEscalation = 'critical';
      else if (daysUntilDue <= 7) nextEscalation = 'high';
      if (nextEscalation !== escalationLevel) {
        await supabaseAdmin.from('tax_liabilities').update({
          escalation_level: nextEscalation,
        }).eq('id', liabilityId);
        await supabaseAdmin.from('filing_activity_logs').insert({
          liability_id: liabilityId,
          org_id: orgId,
          event_type: 'auto_escalation',
          message: `Escalation automatically set to ${nextEscalation}.`,
          metadata: {
            previous_level: escalationLevel,
            next_level: nextEscalation,
            days_to_due: daysUntilDue,
          },
          created_by: actorUserId,
        });
        escalationsChanged += 1;
      }

      let stageKey: string | null = null;
      if (daysUntilDue === 3) stageKey = 't_minus_3';
      else if (daysUntilDue === 0) stageKey = 'due_today';
      else if (daysUntilDue === -3) stageKey = 'overdue_plus_3';
      if (stageKey) {
        const existing = await supabaseAdmin
          .from('filing_reminder_dispatches')
          .select('id')
          .eq('liability_id', liabilityId)
          .eq('stage_key', stageKey)
          .eq('dispatched_on', todayIso)
          .limit(1);
        if ((existing.data ?? []).length === 0) {
          await supabaseAdmin.from('filing_reminder_dispatches').insert({
            liability_id: liabilityId,
            stage_key: stageKey,
            dispatched_on: todayIso,
          });
          await supabaseAdmin.from('filing_activity_logs').insert({
            liability_id: liabilityId,
            org_id: orgId,
            event_type: 'auto_reminder_sent',
            message: `Automatic filing reminder prepared for stage ${stageKey}.`,
            metadata: { stage_key: stageKey, days_to_due: daysUntilDue },
            created_by: actorUserId,
          });
          remindersCreated += 1;
        }
      }
    }

    await supabaseAdmin.from('filing_automation_runs').insert({
      org_id: orgId,
      reminders_created: remindersCreated,
      escalations_changed: escalationsChanged,
      triggered_by: actorUserId,
      run_mode: runMode,
      run_status: 'success',
      error_message: null,
    });

    return new Response(
      JSON.stringify({
        ok: true,
        org_id: orgId,
        reminders_created: remindersCreated,
        escalations_changed: escalationsChanged,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
  } catch (error) {
    try {
      const supabaseAdmin = createClient(
        Deno.env.get('SUPABASE_URL')!,
        Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
      );
      const requestedOrgId = requestBody?.org_id?.toString();
      const runMode = requestBody?.run_mode?.toString() ?? 'manual';
      if (requestedOrgId) {
        await supabaseAdmin.from('filing_automation_runs').insert({
          org_id: requestedOrgId,
          reminders_created: 0,
          escalations_changed: 0,
          triggered_by: null,
          run_mode: runMode,
          run_status: 'failed',
          error_message: error instanceof Error ? error.message : 'Unknown error',
        });
      }
    } catch (_) {
      // Swallow logging errors, return original failure.
    }
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : 'Unknown error' }),
      {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
  }
});
