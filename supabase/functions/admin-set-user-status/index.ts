// Admin user activation/deactivation (FR-ADM-06/07, FR-AUTH-11/12).
//
// The service-role key never reaches the client (AGENTS.md hard rule 1):
// the browser calls this function with the admin's JWT; the function
// verifies the caller really is an admin (using their own token against
// is_admin()), then uses the service-role client to ban/unban the target,
// revoke their sessions, and sync profiles.is_active.
//
// Deactivation is a ban (auth.admin), so the target loses API access
// immediately regardless of the profiles column.
//
// Deploy:  supabase functions deploy admin-set-user-status
// Secrets: set automatically by Supabase (SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY,
//          SUPABASE_ANON_KEY).

import { createClient } from 'jsr:@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const { userId, active } = await req.json();
    if (typeof userId !== 'string' || typeof active !== 'boolean') {
      return json({ error: 'userId (string) and active (boolean) are required' }, 400);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

    // Client scoped to the CALLER'S JWT, used only to verify admin status.
    const callerClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: req.headers.get('Authorization')! } },
    });
    const { data: isAdmin, error: adminCheckError } =
      await callerClient.rpc('is_admin');
    if (adminCheckError || !isAdmin) {
      return json({ error: 'Admin access required' }, 403);
    }

    // The target must exist and be a pet owner (admins manage owners, not
    // other admins — role changes are dev-team-only via Supabase).
    const adminClient = createClient(supabaseUrl, serviceRoleKey);
    const { data: target, error: targetError } = await adminClient
      .from('profiles')
      .select('id, role, is_active')
      .eq('id', userId)
      .single();
    if (targetError) {
      // Surface the real PostgREST error (grant/RLS/config issues hide as
      // "no row" if swallowed).
      return json(
          { error: `Profile lookup failed: ${targetError.code ?? ''} ${targetError.message}` },
          500);
    }
    if (!target) {
      return json({ error: 'User not found' }, 404);
    }
    if (target.role === 'admin') {
      return json({ error: 'Admin accounts cannot be deactivated here' }, 400);
    }
    if (target.is_active === active) {
      return json({ ok: true, already: true }); // idempotent
    }

    // Deactivate = ban (instant loss of API access) + revoke all sessions.
    // ban_duration takes a Go-style duration string; ~100 years stands in
    // for "indefinite", "0s" lifts a ban.
    const { error: banError } = await adminClient.auth.admin.updateUserById(
      userId,
      { ban_duration: active ? '0s' : '876000h' },
    );
    if (banError) {
      return json({ error: `Auth update failed: ${banError.message}` }, 500);
    }
    if (!active) {
      await adminClient.auth.admin.signOut(userId, 'global');
    }

    const { error: profileError } = await adminClient
      .from('profiles')
      .update({ is_active: active })
      .eq('id', userId);
    if (profileError) {
      return json({ error: `Status sync failed: ${profileError.message}` }, 500);
    }

    return json({ ok: true, userId, active });
  } catch (err) {
    return json({ error: String(err) }, 500);
  }
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}
