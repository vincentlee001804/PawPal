import { useEffect, useRef, useState } from 'react';
import { Navigate, Route, Routes, useNavigate } from 'react-router-dom';
import { Box, CircularProgress, Snackbar, Button } from '@mui/material';
import { supabase, isAdmin } from './lib/supabase';
import { useInactivityLogout, consumeInactivitySignout } from './lib/session';
import Layout from './components/Layout';
import SignInPage from './pages/SignInPage';
import DashboardPage from './pages/DashboardPage';
import UsersPage from './pages/UsersPage';
import ListingsPage from './pages/ListingsPage';
import CataloguesPage from './pages/CataloguesPage';
import ReportsPage from './pages/ReportsPage';

type AuthState = 'loading' | 'signed-out' | 'admin' | 'not-admin';

export default function App() {
  const [auth, setAuth] = useState<AuthState>('loading');
  const [signoutWarning, setSignoutWarning] = useState(false);
  const [signedOutForInactivity, setSignedOutForInactivity] = useState(false);
  const nonAdminSignoutRef = useRef(false);
  const navigate = useNavigate();

  useEffect(() => {
    let cancelled = false;

    const check = async () => {
      const { data } = await supabase.auth.getSession();
      if (!data.session) {
        // Never overwrite an active non-admin gate warning with 'signed-out'
        // (e.g. overlapping StrictMode/double check() runs racing signOut).
        if (!cancelled && !nonAdminSignoutRef.current) setAuth('signed-out');
        return;
      }
      const admin = await isAdmin();
      if (cancelled) return;
      if (!admin) {
        nonAdminSignoutRef.current = true;
        setAuth('not-admin');
        // Local scope only: a non-admin opening Web Admin must not revoke
        // their mobile app sessions on other devices (FR-ADM-01/02).
        await supabase.auth.signOut({ scope: 'local' });
        if (!cancelled) setAuth('not-admin');
      } else {
        setAuth('admin');
      }
    };

    check();
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((event, session) => {
      if (session) {
        nonAdminSignoutRef.current = false;
        // Re-run the admin gate on fresh sign-in without window.reload.
        // Deferred via setTimeout to escape Supabase's auth lock before
        // calling getSession()/isAdmin() (avoids lock deadlock).
        if (event === 'SIGNED_IN') {
          setTimeout(() => {
            if (cancelled) return;
            setAuth('loading');
            check();
          }, 0);
        }
        return;
      }
      if (!session) {
        if (nonAdminSignoutRef.current) {
          // Preserve the 'not-admin' gate state across duplicate SIGNED_OUT
          // events until a real session signs in — do not clear the flag here.
          setAuth('not-admin');
          navigate('/sign-in', { replace: true });
          return;
        }
        setSignoutWarning(false);
        setSignedOutForInactivity(consumeInactivitySignout());
        setAuth('signed-out');
        navigate('/sign-in', { replace: true });
      }
    });
    return () => {
      cancelled = true;
      subscription.unsubscribe();
    };
  }, [navigate]);

  useInactivityLogout(auth === 'admin', () => setSignoutWarning(true));

  if (auth === 'loading') {
    return (
      <Box sx={{ display: 'grid', placeItems: 'center', height: '100vh' }}>
        <CircularProgress />
      </Box>
    );
  }

  if (auth !== 'admin') {
    return (
      <Routes>
        <Route
          path="/sign-in"
          element={
            <SignInPage
              notAdmin={auth === 'not-admin'}
              inactive={signedOutForInactivity}
            />
          }
        />
        <Route path="*" element={<Navigate to="/sign-in" replace />} />
      </Routes>
    );
  }

  return (
    <>
      <Snackbar
        open={signoutWarning}
        onClose={() => setSignoutWarning(false)}
        message="You'll be signed out in 5 minutes due to inactivity."
        action={
          <Button
            color="inherit"
            size="small"
            onClick={() => setSignoutWarning(false)}
          >
            Stay signed in
          </Button>
        }
        anchorOrigin={{ vertical: 'bottom', horizontal: 'center' }}
      />
      <Routes>
      <Route element={<Layout />}>
        <Route path="/" element={<Navigate to="/dashboard" replace />} />
        <Route path="/dashboard" element={<DashboardPage />} />
        <Route path="/users" element={<UsersPage />} />
        <Route path="/listings" element={<ListingsPage />} />
        <Route path="/catalogues" element={<CataloguesPage />} />
        <Route path="/reports" element={<ReportsPage />} />
        <Route path="*" element={<Navigate to="/dashboard" replace />} />
      </Route>
    </Routes>
    </>
  );
}
