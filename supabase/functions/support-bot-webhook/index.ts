import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

serve(async (req) => {
    if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

    const { ticket_id, user_message } = await req.json();
    const geminiApiKey = Deno.env.get('GEMINI_API_KEY')!;

    // 1. Call Gemini for an automated response
    const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=${geminiApiKey}`, {
        method: 'POST',
        body: JSON.stringify({
            contents: [{ parts: [{ text: `User query: ${user_message}. Provide a helpful response related to Nigerian tax.` }] }]
        })
    });

    const data = await response.json();
    const botReply = data.candidates?.[0]?.content?.parts?.[0]?.text || "I'm having trouble processing that. A human agent will be with you shortly.";

    // 2. Save bot reply to database
    const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
    await supabaseAdmin
        .from('support_messages')
        .insert({ ticket_id, sender_id: 'bot_id', message_text: botReply });

    return new Response(JSON.stringify({ reply: botReply }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
});
