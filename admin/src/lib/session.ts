import { useEffect } from 'react';
import { supabase } from './supabase';

// FR-ADM-20: sign out after 60 minutes of inactivity. Any pointer or key
// activity resets the clock; the logout happens silently and the auth
// listener in App redirects to the sign-in screen.
const INACTIVITY_MS = 60 * 60 * 1000;

export function useInactivityLogout(enabled: boolean) {
  useEffect(() => {
    if (!enabled) return;
    let timer: ReturnType<typeof setTimeout>;

    const logout = async () => {
      await supabase.auth.signOut();
    };
    const reset = () => {
      clearTimeout(timer);
      timer = setTimeout(logout, INACTIVITY_MS);
    };

    const events = ['pointerdown', 'keydown', 'wheel'] as const;
    events.forEach((e) => window.addEventListener(e, reset, { passive: true }));
    reset();

    return () => {
      clearTimeout(timer);
      events.forEach((e) => window.removeEventListener(e, reset));
    };
  }, [enabled]);
}
