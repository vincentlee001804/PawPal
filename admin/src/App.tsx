import { useEffect, useState } from 'react';
import { Navigate, Route, Routes, useNavigate } from 'react-router-dom';
import { Box, CircularProgress } from '@mui/material';
import { supabase, isAdmin } from './lib/supabase';
import { useInactivityLogout } from './lib/session';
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
        setAuth('signed-out');
        navigate('/sign-in', { replace: true });
      }
    });
    return () => {
      cancelled = true;
      subscription.unsubscribe();
    };
  }, [navigate]);

  useInactivityLogout(auth === 'admin');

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
        <Route path="/sign-in" element={<SignInPage notAdmin={auth === 'not-admin'} />} />
        <Route path="*" element={<Navigate to="/sign-in" replace />} />
      </Routes>
    );
  }

  return (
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
  );
}
