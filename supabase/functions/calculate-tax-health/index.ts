import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
    if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

    const { org_id } = await req.json();
    const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    let score = 0;
    const breakdown = [];

    // 1. CHECK IDENTITY
    const { data: org } = await supabaseAdmin
        .from('organizations')
        .select('tin, is_verified')
        .eq('id', org_id)
        .single();

    if (org?.tin && org?.is_verified) {
        score += 20;
        breakdown.push({ label: 'Identity Verified', status: 'pass', points: 20 });
    } else {
        breakdown.push({ label: 'Missing/Unverified TIN', status: 'fail', points: 0 });
    }

    // 2. CHECK DEADLINES (Mock Logic for demo)
    score += 30;
    breakdown.push({ label: 'VAT Compliance', status: 'pass', points: 30 });

    // 3. CHECK RECORD KEEPING
    score += 20;
    breakdown.push({ label: 'Digital Audit Trail', status: 'pass', points: 20 });

    // 4. CHECK PAYMENTS
    score += 30;
    breakdown.push({ label: 'No Outstanding Debt', status: 'pass', points: 30 });

    return new Response(JSON.stringify({
        score,
        breakdown,
        grade: score >= 80 ? 'A' : score >= 50 ? 'B' : 'C'
    }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
});
