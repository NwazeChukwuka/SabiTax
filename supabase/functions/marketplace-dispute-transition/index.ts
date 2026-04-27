import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

async function getIdempotentResponse(
  supabaseAdmin: ReturnType<typeof createClient>,
  functionName: string,
  actorUserId: string,
  key: string | null,
) {
  if (!key) return null;
  const existing = await supabaseAdmin
    .from('marketplace_idempotency_keys')
    .select('response_payload, status_code')
    .eq('function_name', functionName)
    .eq('actor_user_id', actorUserId)
    .eq('idempotency_key', key)
    .limit(1);
  if ((existing.data ?? []).length === 0) return null;
  return existing.data?.[0] ?? null;
}

async function saveIdempotentResponse(
  supabaseAdmin: ReturnType<typeof createClient>,
  functionName: string,
  actorUserId: string,
  key: string | null,
  responsePayload: Record<string, unknown>,
  statusCode = 200,
) {
  if (!key) return;
  await supabaseAdmin.from('marketplace_idempotency_keys').upsert(
    {
      function_name: functionName,
      actor_user_id: actorUserId,
      idempotency_key: key,
      response_payload: responsePayload,
      status_code: statusCode,
    },
    { onConflict: 'function_name,actor_user_id,idempotency_key' },
  );
}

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

    const idempotencyKey = req.headers.get('x-idempotency-key');
    const replay = await getIdempotentResponse(
      supabaseAdmin,
      'marketplace-dispute-transition',
      actorUserId,
      idempotencyKey,
    );
    if (replay) {
      return new Response(JSON.stringify(replay.response_payload), {
        status: Number(replay.status_code ?? 200),
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const body = await req.json();
    const action = body?.action?.toString() ?? 'open';
    if (action === 'open') {
      const engagementId = body?.engagement_id?.toString();
      const disputeType = body?.dispute_type?.toString() ?? 'other';
      const reason = body?.reason?.toString();
      const raisedByUserId = body?.raised_by_user_id?.toString();
      if (!engagementId || !reason || !raisedByUserId) {
        throw new Error('Invalid dispute payload.');
      }
      if (actorUserId !== raisedByUserId) {
        throw new Error('You can only open a dispute as yourself.');
      }

      const rows = await supabaseAdmin
        .from('marketplace_disputes')
        .insert({
          engagement_id: engagementId,
          raised_by_user_id: raisedByUserId,
          dispute_type: disputeType,
          reason,
          status: 'open',
        })
        .select('id')
        .limit(1);
      const disputeId = rows.data?.[0]?.id?.toString() ?? '';
      if (!disputeId) throw new Error('Could not open dispute.');
      const payload = { ok: true, dispute_id: disputeId, status: 'open' };
      await saveIdempotentResponse(
        supabaseAdmin,
        'marketplace-dispute-transition',
        actorUserId,
        idempotencyKey,
        payload,
      );
      return new Response(
        JSON.stringify(payload),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const disputeId = body?.dispute_id?.toString();
    const status = body?.status?.toString();
    if (!disputeId || !status) {
      throw new Error('Dispute update payload is incomplete.');
    }
    const allowed = ['under_review', 'resolved', 'rejected'];
    if (!allowed.includes(status)) {
      throw new Error('Unsupported dispute status transition.');
    }
    const currentRows = await supabaseAdmin
      .from('marketplace_disputes')
      .select('id, raised_by_user_id, status')
      .eq('id', disputeId)
      .limit(1);
    const dispute = currentRows.data?.[0];
    if (!dispute) {
      throw new Error('Dispute not found.');
    }
    if (actorUserId !== dispute.raised_by_user_id) {
      const teamRows = await supabaseAdmin
        .from('marketplace_agent_profiles')
        .select('id')
        .eq('agent_user_id', actorUserId)
        .eq('is_sabitax_team', true)
        .limit(1);
      if ((teamRows.data ?? []).length === 0) {
        throw new Error('Only the reporter or SabiTax team can update this dispute.');
      }
    }

    const currentStatus = dispute.status?.toString() ?? 'open';
    const transitionMap: Record<string, string[]> = {
      open: ['under_review', 'resolved', 'rejected'],
      under_review: ['resolved', 'rejected'],
      resolved: [],
      rejected: [],
    };
    if (!(transitionMap[currentStatus] ?? []).includes(status)) {
      throw new Error(`Invalid dispute status transition from ${currentStatus} to ${status}.`);
    }

    await supabaseAdmin
      .from('marketplace_disputes')
      .update({
        status,
        resolved_at: status === 'resolved' || status === 'rejected' ? new Date().toISOString() : null,
      })
      .eq('id', disputeId);

    const payload = { ok: true, dispute_id: disputeId, status };
    await saveIdempotentResponse(
      supabaseAdmin,
      'marketplace-dispute-transition',
      actorUserId,
      idempotencyKey,
      payload,
    );
    return new Response(
      JSON.stringify(payload),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : 'Unknown error' }),
      { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
