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
  TextField,
  Typography,
} from '@mui/material';
import PetsIcon from '@mui/icons-material/Pets';
import { supabase } from '../lib/supabase';
import { pawpalColors } from '../theme';

export default function SignInPage({ notAdmin }: { notAdmin: boolean }) {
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
    // App re-checks is_admin and routes accordingly on session change.
    navigate('/dashboard', { replace: true });
    window.location.reload(); // re-run the auth gate with the fresh session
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
            </Box>
          </form>
        </CardContent>
      </Card>
    </Container>
  );
}
