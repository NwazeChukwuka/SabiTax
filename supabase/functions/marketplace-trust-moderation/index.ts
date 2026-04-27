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

    const teamRows = await supabaseAdmin
      .from('marketplace_agent_profiles')
      .select('id')
      .eq('agent_user_id', actorUserId)
      .eq('is_sabitax_team', true)
      .limit(1);
    if ((teamRows.data ?? []).length === 0) {
      throw new Error('Only SabiTax moderation team can perform this action.');
    }

    const body = await req.json();
    const action = body?.action?.toString() ?? '';

    if (action === 'resolve_report') {
      const reportId = body?.report_id?.toString();
      const status = body?.status?.toString() ?? 'resolved';
      const resolutionNote = body?.resolution_note?.toString() ?? 'Handled by moderation team';
      if (!reportId) throw new Error('Report ID is required.');
      if (!['resolved', 'rejected', 'in_review'].includes(status)) {
        throw new Error('Invalid report status.');
      }
      await supabaseAdmin
        .from('marketplace_abuse_reports')
        .update({
          status,
          resolution_note: resolutionNote,
          resolved_at: status === 'resolved' || status === 'rejected' ? new Date().toISOString() : null,
        })
        .eq('id', reportId);
      await supabaseAdmin.from('marketplace_moderation_audit_logs').insert({
        action_type: 'resolve_report',
        actor_user_id: actorUserId,
        target_report_id: reportId,
        metadata: { status, resolution_note: resolutionNote },
      });
      return new Response(
        JSON.stringify({ ok: true, action, report_id: reportId, status }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    if (action === 'set_trust_flag') {
      const userId = body?.user_id?.toString();
      const trustStatus = body?.trust_status?.toString() ?? 'standard';
      const kycLevel = body?.kyc_level?.toString() ?? 'none';
      const isBlocked = Boolean(body?.is_blocked ?? false);
      const notes = body?.notes?.toString() ?? null;
      if (!userId) throw new Error('User ID is required.');
      await supabaseAdmin.from('marketplace_user_trust_flags').upsert(
        {
          user_id: userId,
          trust_status: trustStatus,
          kyc_level: kycLevel,
          is_blocked: isBlocked,
          notes,
          updated_at: new Date().toISOString(),
        },
        { onConflict: 'user_id' },
      );
      await supabaseAdmin.from('marketplace_moderation_audit_logs').insert({
        action_type: 'set_trust_flag',
        actor_user_id: actorUserId,
        target_user_id: userId,
        metadata: {
          trust_status: trustStatus,
          kyc_level: kycLevel,
          is_blocked: isBlocked,
          notes,
        },
      });
      return new Response(
        JSON.stringify({ ok: true, action, user_id: userId, trust_status: trustStatus, is_blocked: isBlocked }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    throw new Error('Unsupported moderation action.');
  } catch (error) {
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : 'Unknown error' }),
      { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
