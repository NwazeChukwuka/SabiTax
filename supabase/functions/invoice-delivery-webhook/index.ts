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
    const body = await req.json();
    const invoiceId = body?.invoice_id?.toString();
    const providerMessageId = body?.provider_message_id?.toString();
    const payload = body?.payload;
    const deliveryStatus = body?.delivery_status?.toString();
    if (!invoiceId || !providerMessageId || !payload) {
      throw new Error('invoice_id, provider_message_id, and payload are required.');
    }
    const allowed = ['not_sent', 'sent', 'delivered', 'viewed'];
    if (!deliveryStatus || !allowed.includes(deliveryStatus)) {
      throw new Error('delivery_status must be one of not_sent, sent, delivered, viewed.');
    }

    const nowIso = new Date().toISOString();
    const updatePayload: Record<string, unknown> = {
      delivery_provider_message_id: providerMessageId,
      delivery_webhook_payload: payload,
      delivery_status: deliveryStatus,
      last_activity_at: nowIso,
    };
    if (deliveryStatus === 'sent') {
      updatePayload.last_sent_at = nowIso;
    }

    await supabaseAdmin.from('invoices').update(updatePayload).eq('id', invoiceId);
    await supabaseAdmin.from('invoice_activity_logs').insert({
      invoice_id: invoiceId,
      event_type: 'delivery_webhook_received',
      message: `Delivery webhook recorded with status ${deliveryStatus}.`,
      metadata: {
        provider_message_id: providerMessageId,
        delivery_status: deliveryStatus,
      },
    });

    return new Response(JSON.stringify({ ok: true }), {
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
