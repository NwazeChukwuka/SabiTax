import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { createHmac, timingSafeEqual } from 'https://deno.land/std@0.177.0/node/crypto.ts';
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
    const body = await req.text();
    const event = JSON.parse(body);

    const paystackSignature = req.headers.get('x-paystack-signature');
    const flutterwaveSignature = req.headers.get('verif-hash');
    const provider = paystackSignature ? 'paystack' : 'flutterwave';

    let isValid = false;
    if (provider === 'paystack') {
      const secret = Deno.env.get('PAYSTACK_SECRET_KEY');
      if (!secret || !paystackSignature) {
        throw new Error('Missing Paystack signature/secret.');
      }
      const hash = createHmac('sha512', secret).update(body).digest('hex');
      isValid = hash === paystackSignature;
    } else {
      const secretHash = Deno.env.get('FLUTTERWAVE_WEBHOOK_HASH') ?? '';
      if (!flutterwaveSignature || !secretHash) {
        throw new Error('Missing Flutterwave signature/hash.');
      }
      const left = new TextEncoder().encode(flutterwaveSignature);
      const right = new TextEncoder().encode(secretHash);
      isValid = left.length === right.length && timingSafeEqual(left, right);
    }

    const txRef =
      provider === 'paystack'
        ? event?.data?.reference?.toString()
        : event?.data?.tx_ref?.toString();
    if (!txRef) {
      throw new Error('Transaction reference not found in webhook payload.');
    }

    const txRows = await supabaseAdmin
      .from('payment_transactions')
      .select('id, org_id, amount_kobo, metadata')
      .eq('reference', txRef)
      .limit(1);
    if (!txRows.data || txRows.data.length === 0) {
      throw new Error('No matching payment transaction.');
    }

    const tx = txRows.data[0];
    const orgId = tx.org_id?.toString();
    const amountKobo = Number(tx.amount_kobo ?? 0);
    const metadata = (tx.metadata ?? {}) as Record<string, unknown>;
    const planId = (metadata['plan_id']?.toString() ?? 'starter');

    await supabaseAdmin.from('billing_webhook_events').insert({
      org_id: orgId,
      provider,
      reference: txRef,
      signature: provider === 'paystack' ? paystackSignature : flutterwaveSignature,
      is_verified: isValid,
      payload: event,
    });

    if (!isValid) {
      await supabaseAdmin
        .from('payment_transactions')
        .update({ status: 'failed' })
        .eq('reference', txRef);
      return new Response('Invalid signature', {
        status: 401,
        headers: corsHeaders,
      });
    }

    const success =
      provider === 'paystack'
        ? event?.event === 'charge.success'
        : event?.event === 'charge.completed' && event?.data?.status === 'successful';

    const status = success ? 'successful' : 'failed';
    await supabaseAdmin
      .from('payment_transactions')
      .update({ status })
      .eq('reference', txRef);

    if (success && orgId) {
      const starts = new Date();
      const ends = new Date();
      ends.setDate(ends.getDate() + 30);
      const startsDate = starts.toISOString().slice(0, 10);
      const endsDate = ends.toISOString().slice(0, 10);

      await supabaseAdmin.from('billing_subscriptions').insert({
        org_id: orgId,
        plan_id: planId,
        provider,
        status: 'active',
        starts_at: startsDate,
        ends_at: endsDate,
      });
      await supabaseAdmin.from('organizations').update({
        plan_id: planId,
        sub_status: 'active',
        plan_expiry_date: ends.toISOString(),
      }).eq('id', orgId);
      await supabaseAdmin.from('billing_receipts').insert({
        org_id: orgId,
        transaction_id: tx.id,
        receipt_number: `RCPT-${Date.now()}`,
        amount_kobo: amountKobo,
      });
    }

    return new Response('Webhook processed', {
      status: 200,
      headers: corsHeaders,
    });
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : 'Unknown error' }),
      {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
  }
});
