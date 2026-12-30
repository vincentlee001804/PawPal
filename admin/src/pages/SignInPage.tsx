import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  CircularProgress,
  Container,
  Divider,
  TextField,
  Typography,
} from '@mui/material';
import PetsIcon from '@mui/icons-material/Pets';
import { supabase } from '../lib/supabase';
import { pawpalColors } from '../theme';

export default function SignInPage({
  notAdmin,
  inactive = false,
}: {
  notAdmin: boolean;
  inactive?: boolean;
}) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const navigate = useNavigate();

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    const { error: signInError } = await supabase.auth.signInWithPassword({
      email,
      password,
    });
    if (signInError) {
      setError(signInError.message);
      setBusy(false);
      return;
    }
    // App's auth state listener re-checks is_admin on SIGNED_IN without a
    // full page reload (reloading immediately raced session persistence).
    navigate('/dashboard', { replace: true });
  };

  return (
    <Container maxWidth="xs" sx={{ minHeight: '100vh', display: 'grid', placeItems: 'center' }}>
      <Card sx={{ width: '100%' }}>
        <CardContent sx={{ p: 4 }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 3 }}>
            <Box
              sx={{
                width: 44,
                height: 44,
                borderRadius: '50%',
                bgcolor: pawpalColors.primary,
                display: 'grid',
                placeItems: 'center',
                color: '#fff',
              }}
            >
              <PetsIcon />
            </Box>
            <Box>
              <Typography variant="h5" lineHeight={1.1}>
                PawPal
              </Typography>
              <Typography variant="caption" color="text.secondary">
                ADMIN PANEL
              </Typography>
            </Box>
          </Box>

          {notAdmin && (
            <Alert severity="warning" sx={{ mb: 2 }}>
              That account is not an admin. Admin access is granted by the
              development team only.
            </Alert>
          )}
          {inactive && (
            <Alert severity="info" sx={{ mb: 2 }}>
              You were signed out due to inactivity. Sign in again to continue.
            </Alert>
          )}
          {error && (
            <Alert severity="error" sx={{ mb: 2 }}>
              {error}
            </Alert>
          )}

          <form onSubmit={submit}>
            <Box sx={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
              <TextField
                label="Email"
                type="email"
                required
                fullWidth
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
              <TextField
                label="Password"
                type="password"
                required
                fullWidth
                value={password}
                onChange={(e) => setPassword(e.target.value)}
              />
              <Button
                type="submit"
                variant="contained"
                size="large"
                disabled={busy}
                startIcon={busy ? <CircularProgress size={18} color="inherit" /> : undefined}
              >
                {busy ? 'Signing in…' : 'Sign In'}
              </Button>

              <Divider>
                <Typography variant="body2" color="text.secondary">
                  or continue with
                </Typography>
              </Divider>
              {/*
                Google OAuth (FR-AUTH-12): signing in with Google alone never
                grants admin — the role check in App still gates access, so
                only dev-team-approved admin accounts get past the sign-in
                screen either way.
              */}
              <Button
                variant="outlined"
                size="large"
                disabled={busy}
                onClick={async () => {
                  setBusy(true);
                  const { error: oauthError } = await supabase.auth.signInWithOAuth({
                    provider: 'google',
                    options: { redirectTo: window.location.origin },
                  });
                  if (oauthError) {
                    setError(oauthError.message);
                    setBusy(false);
                  }
                  // On success the browser navigates to Google and back;
                  // App's auth gate runs on return.
                }}
              >
                Google
              </Button>
            </Box>
          </form>
        </CardContent>
      </Card>
    </Container>
  );
}
