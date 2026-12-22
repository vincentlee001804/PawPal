import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined;

// Missing config is surfaced as a setup screen by main.tsx — never as a blank
// page (the module must still load so that screen can render).
export const configError: string | null =
  !url || !anonKey
    ? 'Missing VITE_SUPABASE_URL / VITE_SUPABASE_ANON_KEY. Copy admin/.env.example to admin/.env and fill them in.'
    : null;

export const supabase = createClient(url ?? 'https://placeholder.invalid', anonKey ?? 'placeholder');

export async function isAdmin(): Promise<boolean> {
  const { data, error } = await supabase.rpc('is_admin');
  return !error && data === true;
}

/** Calls the admin-set-user-status Edge Function with the current session. */
export async function setUserStatus(
  userId: string,
  active: boolean,
): Promise<{ ok: boolean; error?: string }> {
  const { data } = await supabase.auth.getSession();
  const token = data.session?.access_token;
  if (!token) return { ok: false, error: 'Not signed in' };
  const res = await fetch(`${url}/functions/v1/admin-set-user-status`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ userId, active }),
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok) return { ok: false, error: body.error ?? `HTTP ${res.status}` };
  return { ok: true };
}
