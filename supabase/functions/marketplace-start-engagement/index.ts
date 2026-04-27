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
      'marketplace-start-engagement',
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
    const requestId = body?.request_id?.toString();
    const clientUserId = body?.client_user_id?.toString();
    const agentUserId = body?.agent_user_id?.toString();
    const totalFeeKobo = Number(body?.total_fee_kobo ?? 0);
    if (!requestId || !clientUserId || !agentUserId || totalFeeKobo <= 0) {
      throw new Error('Invalid engagement payload.');
    }
    if (actorUserId !== clientUserId && actorUserId !== agentUserId) {
      throw new Error('Only participants can start the engagement.');
    }

    const existing = await supabaseAdmin
      .from('marketplace_engagements')
      .select('id')
      .eq('request_id', requestId)
      .eq('client_user_id', clientUserId)
      .eq('agent_user_id', agentUserId)
      .in('status', ['active', 'pending', 'in_progress'])
      .limit(1);
    if ((existing.data ?? []).length > 0) {
      const payload = { ok: true, engagement_id: existing.data![0].id, reused: true };
      await saveIdempotentResponse(
        supabaseAdmin,
        'marketplace-start-engagement',
        actorUserId,
        idempotencyKey,
        payload,
      );
      return new Response(
        JSON.stringify(payload),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const engagementRows = await supabaseAdmin
      .from('marketplace_engagements')
      .insert({
        request_id: requestId,
        client_user_id: clientUserId,
        agent_user_id: agentUserId,
        status: 'active',
        total_fee_kobo: totalFeeKobo,
      })
      .select('id')
      .limit(1);
    const engagementId = engagementRows.data?.[0]?.id?.toString() ?? '';
    if (!engagementId) {
      throw new Error('Could not create engagement.');
    }

    const convoRows = await supabaseAdmin
      .from('marketplace_conversations')
      .insert({
        engagement_id: engagementId,
        channel_type: 'in_app',
      })
      .select('id')
      .limit(1);
    const conversationId = convoRows.data?.[0]?.id?.toString() ?? '';
    if (conversationId) {
      await supabaseAdmin.from('marketplace_conversation_participants').insert([
        { conversation_id: conversationId, user_id: clientUserId, role: 'client' },
        { conversation_id: conversationId, user_id: agentUserId, role: 'agent' },
      ]);
    }

    await supabaseAdmin
      .from('marketplace_client_requests')
      .update({ status: 'assigned' })
      .eq('id', requestId);

    const payload = { ok: true, engagement_id: engagementId, conversation_id: conversationId };
    await saveIdempotentResponse(
      supabaseAdmin,
      'marketplace-start-engagement',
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
