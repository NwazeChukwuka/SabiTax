import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { corsHeaders } from '../_shared/cors.ts';

// --- LOGIC 1: NTA 2025 (Year >= 2026) ---
const NTA_2025_BANDS = [
    { limit: 800000, rate: 0.00 },
    { limit: 2200000, rate: 0.15 },
    { limit: 9000000, rate: 0.18 },
    { limit: 13000000, rate: 0.21 },
    { limit: 25000000, rate: 0.23 },
    { limit: Infinity, rate: 0.25 },
];

export function calculateNTA2025(grossIncome: number, pension: number, nhf: number, rentPaid: number) {
    if (grossIncome <= 1200000) {
        return { taxDue: 0, taxableIncome: 0, details: "NTA 2025 Rules: ₦1.2M GAI Exemption" };
    }
    const rentRelief = Math.min(rentPaid * 0.20, 500000);
    const totalDeductions = pension + nhf + rentRelief;
    let taxableIncome = grossIncome - totalDeductions;

    if (taxableIncome <= 800000) {
        return { taxDue: 0, taxableIncome, details: "NTA 2025 Rules" };
    }

    let taxDue = 0;
    let remainingForBands = taxableIncome;
    for (const band of NTA_2025_BANDS) {
        if (remainingForBands <= 0) break;
        const taxableInBand = Math.min(remainingForBands, band.limit);
        taxDue += taxableInBand * band.rate;
        remainingForBands -= taxableInBand;
    }
    return { grossIncome, totalDeductions, taxableIncome, taxDue, details: "NTA 2025 Rules" };
}

// --- LOGIC 2: PRE-2026 (Old Finance Act) ---
const PRE_2026_BANDS = [
    { limit: 300000, rate: 0.07 },
    { limit: 300000, rate: 0.11 },
    { limit: 500000, rate: 0.15 },
    { limit: 500000, rate: 0.19 },
    { limit: 1600000, rate: 0.21 },
    { limit: Infinity, rate: 0.24 },
];

export function calculatePre2026(grossIncome: number, pension: number, nhf: number) {
    const craFromGross = grossIncome * 0.20;
    const statutoryRelief = 200000;
    const consolidatedRelief = statutoryRelief + craFromGross;
    const totalDeductions = consolidatedRelief + pension + nhf;

    let taxableIncome = grossIncome - totalDeductions;
    if (taxableIncome <= 0) {
        return { taxDue: 0, taxableIncome: 0, details: "Pre-2026 Rules (CRA)" };
    }

    let taxDue = 0;
    let remainingIncome = taxableIncome;
    for (const band of PRE_2026_BANDS) {
        if (remainingIncome <= 0) break;
        const taxableInBand = Math.min(remainingIncome, band.limit);
        taxDue += taxableInBand * band.rate;
        remainingIncome -= taxableInBand;
    }
    return { grossIncome, totalDeductions, taxableIncome, taxDue, details: "Pre-2026 Rules (CRA)" };
}

// --- MAIN SERVER ---
serve(async (req) => {
    if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

    const body = await req.json();
    const financial_year = body?.financial_year ?? body?.assessment_year;
    const grossAnnualIncome = body?.grossAnnualIncome ?? body?.gross_income ?? 0;
    const pensionContribution = body?.pensionContribution ?? body?.pension_contribution ?? 0;
    const nhfContribution = body?.nhfContribution ?? body?.nhf_contribution ?? 0;
    const rentPaid = body?.rentPaid ?? body?.annual_rent_paid ?? 0;

    if (!financial_year) {
        return new Response('"financial_year" is required.', { status: 400, headers: corsHeaders });
    }

    let result;
    if (financial_year < 2026) {
        result = calculatePre2026(grossAnnualIncome, pensionContribution, nhfContribution);
    } else {
        result = calculateNTA2025(grossAnnualIncome, pensionContribution, nhfContribution, rentPaid);
    }

    return new Response(JSON.stringify(result), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
});
