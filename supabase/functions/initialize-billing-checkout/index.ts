import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const orgId = body?.org_id?.toString();
    const planId = body?.plan_id?.toString();
    const provider = body?.provider?.toString() ?? 'paystack';
    const amountKobo = Number(body?.amount_kobo ?? 0);
    if (!orgId || !planId || amountKobo <= 0) {
      throw new Error('Invalid checkout payload.');
    }

    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const reference = `${provider.toUpperCase()}-${Date.now()}`;
    await supabaseAdmin.from('payment_transactions').insert({
      org_id: orgId,
      reference: reference,
      provider: provider,
      amount_kobo: amountKobo,
      type: 'subscription',
      status: 'pending',
      metadata: { plan_id: planId },
    });

    let checkoutUrl = '';
    if (provider === 'paystack') {
      const paystackSecret = Deno.env.get('PAYSTACK_SECRET_KEY');
      const callback = Deno.env.get('PAYSTACK_CALLBACK_URL') ?? '';
      if (!paystackSecret) throw new Error('PAYSTACK_SECRET_KEY is missing.');
      const response = await fetch('https://api.paystack.co/transaction/initialize', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${paystackSecret}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          amount: amountKobo,
          email: body?.email ?? 'billing@sabitax.local',
          reference: reference,
          callback_url: callback,
          metadata: { org_id: orgId, plan_id: planId },
        }),
      });
      const data = await response.json();
      checkoutUrl = data?.data?.authorization_url ?? '';
    } else if (provider === 'flutterwave') {
      const flutterwaveSecret = Deno.env.get('FLUTTERWAVE_SECRET_KEY');
      const redirectUrl = Deno.env.get('FLUTTERWAVE_REDIRECT_URL') ?? '';
      if (!flutterwaveSecret) throw new Error('FLUTTERWAVE_SECRET_KEY is missing.');
      const response = await fetch('https://api.flutterwave.com/v3/payments', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${flutterwaveSecret}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          tx_ref: reference,
          amount: (amountKobo / 100).toFixed(2),
          currency: 'NGN',
          redirect_url: redirectUrl,
          customer: {
            email: body?.email ?? 'billing@sabitax.local',
            name: body?.customer_name ?? 'SabiTax Customer',
          },
          customizations: {
            title: 'SabiTax Subscription',
            description: `Plan ${planId}`,
          },
          meta: { org_id: orgId, plan_id: planId },
        }),
      });
      const data = await response.json();
      checkoutUrl = data?.data?.link ?? '';
    } else {
      throw new Error('Unsupported billing provider.');
    }

    if (!checkoutUrl) {
      throw new Error('Could not retrieve checkout URL from provider.');
    }

    return new Response(
      JSON.stringify({ ok: true, reference, checkout_url: checkoutUrl }),
      {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      },
    );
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
