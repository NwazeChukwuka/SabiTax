import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

async function calculateNTA2025(turnover: number, assessableProfit: number, fixedAssetsTotal: number, isMne: boolean) {
    const NTA_TURNOVER_THRESHOLD = 100000000; // ₦100 Million
    const NTA_ASSET_THRESHOLD = 250000000; // ₦250 Million
    const DEVELOPMENT_LEVY_RATE = 0.04; // 4%

    let companySizeClassification = 'large';
    let baseTaxRate = 30; // 30% for large

    // New Small Company Exemption (Both turnover AND assets must be below threshold)
    if (turnover <= NTA_TURNOVER_THRESHOLD && fixedAssetsTotal <= NTA_ASSET_THRESHOLD) {
        companySizeClassification = 'small';
        baseTaxRate = 0;
    }

    const citAmount = (assessableProfit * baseTaxRate) / 100;
    const developmentLevy = companySizeClassification === 'large' ? (assessableProfit * DEVELOPMENT_LEVY_RATE) : 0;
    const totalTaxDue = citAmount + developmentLevy;

    return {
        companySizeClassification,
        baseTaxRate,
        citAmount,
        developmentLevy,
        totalTaxDue,
        isMne
    };
}

serve(async (req) => {
    if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

    const body = await req.json();
    const turnover = Number(body?.turnover ?? 0);
    const assessableProfit = Number(body?.assessableProfit ?? body?.assessable_profit ?? 0);
    const fixedAssetsTotal = Number(body?.fixedAssetsTotal ?? body?.fixed_assets_total ?? 0);
    const isMne = body?.isMne === true;

    const result = await calculateNTA2025(turnover, assessableProfit, fixedAssetsTotal, isMne);

    return new Response(JSON.stringify(result), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
});
