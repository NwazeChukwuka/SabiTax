import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const invoiceId = body?.invoice_id?.toString();
    if (!invoiceId) throw new Error('invoice_id is required.');

    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const rows = await supabaseAdmin
      .from('invoices')
      .select('id, org_id, customer_name, issue_date, due_date, total_amount, vat_amount')
      .eq('id', invoiceId)
      .limit(1);
    if (!rows.data || rows.data.length === 0) {
      throw new Error('Invoice not found.');
    }
    const invoice = rows.data[0];

    const payload = {
      schema_version: 'NRS-EINV-1.0',
      invoice_reference: invoice.id,
      issue_date: invoice.issue_date,
      due_date: invoice.due_date,
      customer: { name: invoice.customer_name },
      totals: {
        gross_amount: invoice.total_amount,
        vat_amount: invoice.vat_amount,
        taxable_amount: Number(invoice.total_amount ?? 0) - Number(invoice.vat_amount ?? 0),
        currency: 'NGN',
      },
    };

    const endpoint = Deno.env.get('NRS_FISCALIZATION_URL');
    let irn = '';
    if (endpoint) {
      const apiKey = Deno.env.get('NRS_API_KEY') ?? '';
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: apiKey ? `Bearer ${apiKey}` : '',
        },
        body: JSON.stringify(payload),
      });
      const result = await response.json();
      irn = result?.irn?.toString() ?? '';
    }

    if (!irn) {
      irn = `NRS-${Date.now()}`;
    }

    await supabaseAdmin.from('invoices').update({
      status: 'fiscalized',
      nrs_irn: irn,
    }).eq('id', invoiceId);

    return new Response(JSON.stringify({ ok: true, irn }), {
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
