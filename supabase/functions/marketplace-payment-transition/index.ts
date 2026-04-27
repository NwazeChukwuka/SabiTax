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
      'marketplace-payment-transition',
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
    const action = body?.action?.toString() ?? 'create';
    if (action === 'create') {
      const engagementId = body?.engagement_id?.toString();
      const amountKobo = Number(body?.amount_kobo ?? 0);
      const currency = body?.currency?.toString() ?? 'NGN';
      const paymentType = body?.payment_type?.toString() ?? 'milestone';
      const payerUserId = body?.payer_user_id?.toString();
      const payeeUserId = body?.payee_user_id?.toString();
      if (!engagementId || !payerUserId || !payeeUserId || amountKobo <= 0) {
        throw new Error('Invalid payment payload.');
      }
      if (actorUserId !== payerUserId && actorUserId !== payeeUserId) {
        throw new Error('Only payment participants can create payment records.');
      }

      const rows = await supabaseAdmin
        .from('marketplace_payments')
        .insert({
          engagement_id: engagementId,
          amount_kobo: amountKobo,
          currency,
          payment_type: paymentType,
          status: 'pending',
          payer_user_id: payerUserId,
          payee_user_id: payeeUserId,
        })
        .select('id')
        .limit(1);
      const paymentId = rows.data?.[0]?.id?.toString() ?? '';
      if (!paymentId) throw new Error('Could not create payment.');
      const payload = { ok: true, payment_id: paymentId, status: 'pending' };
      await saveIdempotentResponse(
        supabaseAdmin,
        'marketplace-payment-transition',
        actorUserId,
        idempotencyKey,
        payload,
      );
      return new Response(
        JSON.stringify(payload),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const paymentId = body?.payment_id?.toString();
    const nextStatus = body?.status?.toString();
    if (!paymentId || !nextStatus) {
      throw new Error('Payment update payload is incomplete.');
    }
    const allowed = ['processing', 'successful', 'failed', 'refunded', 'disputed'];
    if (!allowed.includes(nextStatus)) {
      throw new Error('Unsupported payment status transition.');
    }

    const paymentRows = await supabaseAdmin
      .from('marketplace_payments')
      .select('id, payer_user_id, payee_user_id, status')
      .eq('id', paymentId)
      .limit(1);
    const payment = paymentRows.data?.[0];
    if (!payment) throw new Error('Payment not found.');
    if (actorUserId !== payment.payer_user_id && actorUserId !== payment.payee_user_id) {
      throw new Error('Only payment participants can update this payment.');
    }

    const currentStatus = payment.status?.toString() ?? 'pending';
    const transitionMap: Record<string, string[]> = {
      pending: ['processing', 'failed', 'disputed'],
      processing: ['successful', 'failed', 'disputed'],
      successful: ['refunded', 'disputed'],
      failed: [],
      refunded: [],
      disputed: ['refunded', 'successful', 'failed'],
    };
    if (!(transitionMap[currentStatus] ?? []).includes(nextStatus)) {
      throw new Error(`Invalid payment status transition from ${currentStatus} to ${nextStatus}.`);
    }

    await supabaseAdmin
      .from('marketplace_payments')
      .update({ status: nextStatus, settled_at: nextStatus === 'successful' ? new Date().toISOString() : null })
      .eq('id', paymentId);

    const payload = { ok: true, payment_id: paymentId, status: nextStatus };
    await saveIdempotentResponse(
      supabaseAdmin,
      'marketplace-payment-transition',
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
