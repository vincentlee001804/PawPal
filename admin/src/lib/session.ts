import { useEffect, useRef } from 'react';
import { supabase } from './supabase';

// FR-ADM-20: sign out after 60 minutes of inactivity. Any pointer or key
// activity resets the clock. Five minutes before the deadline a warning fires
// so the admin can stay signed in instead of losing unsaved work.
const INACTIVITY_MS = 60 * 60 * 1000;
const WARNING_MS = 5 * 60 * 1000;

// Set when the hook itself forces the sign-out, so App can explain the
// redirect instead of landing on a bare sign-in screen.
let inactivitySignout = false;

/** True exactly once after an inactivity-forced sign-out; resets on read. */
export function consumeInactivitySignout(): boolean {
  const value = inactivitySignout;
  inactivitySignout = false;
  return value;
}

export function useInactivityLogout(enabled: boolean, onWarning?: () => void) {
  const onWarningRef = useRef(onWarning);
  onWarningRef.current = onWarning;

  useEffect(() => {
    if (!enabled) return;
    let timer: ReturnType<typeof setTimeout>;
    let warningTimer: ReturnType<typeof setTimeout>;

    const logout = async () => {
      inactivitySignout = true;
      await supabase.auth.signOut();
    };
    const reset = () => {
      clearTimeout(timer);
      clearTimeout(warningTimer);
      warningTimer = setTimeout(() => onWarningRef.current?.(), INACTIVITY_MS - WARNING_MS);
      timer = setTimeout(logout, INACTIVITY_MS);
    };

    const events = ['pointerdown', 'keydown', 'wheel'] as const;
    events.forEach((e) => window.addEventListener(e, reset, { passive: true }));
    reset();

    return () => {
      clearTimeout(timer);
      clearTimeout(warningTimer);
      events.forEach((e) => window.removeEventListener(e, reset));
    };
  }, [enabled]);
}
