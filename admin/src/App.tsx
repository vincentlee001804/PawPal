import { useEffect, useState } from 'react';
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
  const navigate = useNavigate();

  useEffect(() => {
    let cancelled = false;

    const check = async () => {
      const { data } = await supabase.auth.getSession();
      if (!data.session) {
        if (!cancelled) setAuth('signed-out');
        return;
      }
      const admin = await isAdmin();
      if (cancelled) return;
      setAuth(admin ? 'admin' : 'not-admin');
      if (!admin) await supabase.auth.signOut();
    };

    check();
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((_event, session) => {
      if (!session) {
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
