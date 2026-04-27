import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    const jwt = req.headers.get('Authorization')?.replace('Bearer ', '') ?? '';
    const supabaseUser = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: `Bearer ${jwt}` } } },
    );
    const authRes = await supabaseUser.auth.getUser();
    const actorUserId = authRes.data.user?.id;
    if (!actorUserId) {
      return new Response(JSON.stringify({ ok: false, error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const profileRes = await supabaseAdmin
      .from('profiles')
      .select('org_id')
      .eq('id', actorUserId)
      .limit(1);
    const orgId = profileRes.data?.[0]?.org_id?.toString();
    if (!orgId) throw new Error('No organization found for current user.');

    const invoicesRes = await supabaseAdmin
      .from('invoices')
      .select('id, due_date, balance_due, status')
      .eq('org_id', orgId);
    const rows = invoicesRes.data ?? [];
    const now = new Date();
    const today = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
    const todayIso = today.toISOString().split('T')[0];
    let created = 0;

    for (const item of rows) {
      const invoiceId = item.id?.toString();
      const dueRaw = item.due_date?.toString();
      const balance = Number(item.balance_due ?? 0);
      const status = item.status?.toString() ?? '';
      if (!invoiceId || !dueRaw || balance <= 0 || status === 'paid' || status === 'cancelled') {
        continue;
      }
      const due = new Date(`${dueRaw}T00:00:00.000Z`);
      const daysUntilDue = Math.round((due.getTime() - today.getTime()) / (1000 * 60 * 60 * 24));
      let stageKey: string | null = null;
      if (daysUntilDue === 3) stageKey = 't_minus_3';
      if (daysUntilDue === 0) stageKey = 'due_today';
      if (daysUntilDue === -3) stageKey = 'overdue_plus_3';
      if (!stageKey) continue;

      const existsRes = await supabaseAdmin
        .from('invoice_reminder_dispatches')
        .select('id')
        .eq('invoice_id', invoiceId)
        .eq('stage_key', stageKey)
        .eq('dispatched_on', todayIso)
        .limit(1);
      if ((existsRes.data ?? []).length > 0) continue;

      await supabaseAdmin.from('invoice_reminder_dispatches').insert({
        invoice_id: invoiceId,
        stage_key: stageKey,
        dispatched_on: todayIso,
      });
      await supabaseAdmin.from('invoice_activity_logs').insert({
        invoice_id: invoiceId,
        event_type: 'auto_reminder_sent',
        message: `Automatic reminder prepared for stage ${stageKey}.`,
        metadata: { stage_key: stageKey, actor_user_id: actorUserId },
      });
      await supabaseAdmin.from('invoices').update({
        last_activity_at: new Date().toISOString(),
      }).eq('id', invoiceId);
      created += 1;
    }

    return new Response(JSON.stringify({ ok: true, reminders_created: created }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (error) {
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : 'Unknown error' }),
      {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
  }
});
