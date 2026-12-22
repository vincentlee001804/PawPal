import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Chip,
  CircularProgress,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  MenuItem,
  Pagination,
  Paper,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  TextField,
  Typography,
} from '@mui/material';
import { supabase, setUserStatus } from '../lib/supabase';

// FR-ADM-06/07/08: search, filter, activate/deactivate, view pets
// (view-only). FR-ADM-17: 10 rows per page.
type Profile = {
  id: string;
  email: string | null;
  display_name: string | null;
  role: string;
  is_active: boolean;
  created_at: string;
};

type Pet = { id: string; name: string; species: string; created_at: string };

const PAGE_SIZE = 10;

export default function UsersPage() {
  const [profiles, setProfiles] = useState<Profile[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [query, setQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [page, setPage] = useState(1);
  const [busyId, setBusyId] = useState<string | null>(null);
  const [petsDialog, setPetsDialog] = useState<{ owner: Profile; pets: Pet[] } | null>(null);

  const load = async () => {
    setLoading(true);
    setError(null);
    const { data, error: loadError } = await supabase
      .from('profiles')
      .select('id, email, display_name, role, is_active, created_at')
      .eq('role', 'owner')
      .order('created_at', { ascending: false });
    if (loadError) setError(loadError.message);
    setProfiles((data as Profile[] | null) ?? []);
    setLoading(false);
  };
  useEffect(() => {
    load();
  }, []);

  const filtered = profiles.filter((p) => {
    const q = query.trim().toLowerCase();
    const matchesQuery =
      !q ||
      (p.email ?? '').toLowerCase().includes(q) ||
      (p.display_name ?? '').toLowerCase().includes(q);
    const matchesStatus =
      statusFilter === 'all' ||
      (statusFilter === 'active' ? p.is_active : !p.is_active);
    return matchesQuery && matchesStatus;
  });

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const pageRows = filtered.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);

  const toggle = async (p: Profile) => {
    setBusyId(p.id);
    setError(null);
    const result = await setUserStatus(p.id, !p.is_active);
    if (!result.ok) {
      setError(result.error ?? 'Status change failed');
    }
    await load();
    setBusyId(null);
  };

  const viewPets = async (owner: Profile) => {
    const { data } = await supabase
      .from('pets')
      .select('id, name, species, created_at')
      .eq('owner_id', owner.id)
      .order('created_at', { ascending: false });
    setPetsDialog({ owner, pets: (data as Pet[] | null) ?? [] });
  };

  return (
    <Box>
      <Typography variant="h5" mb={3}>
        Users
      </Typography>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
      )}

      <Stack direction="row" gap={2} flexWrap="wrap" mb={2}>
        <TextField
          label="Search by name or email"
          value={query}
          onChange={(e) => {
            setQuery(e.target.value);
            setPage(1);
          }}
          sx={{ minWidth: 260 }}
        />
        <TextField
          select
          label="Status"
          value={statusFilter}
          onChange={(e) => {
            setStatusFilter(e.target.value as typeof statusFilter);
            setPage(1);
          }}
          sx={{ minWidth: 140 }}
        >
          <MenuItem value="all">All</MenuItem>
          <MenuItem value="active">Active</MenuItem>
          <MenuItem value="inactive">Deactivated</MenuItem>
        </TextField>
      </Stack>

      {loading ? (
        <Box sx={{ display: 'grid', placeItems: 'center', py: 10 }}>
          <CircularProgress />
        </Box>
      ) : (
        <Paper sx={{ borderRadius: 3, overflow: 'hidden' }}>
          <TableContainer>
            <Table>
              <TableHead>
                <TableRow>
                  <TableCell>Name</TableCell>
                  <TableCell>Email</TableCell>
                  <TableCell>Registered</TableCell>
                  <TableCell>Status</TableCell>
                  <TableCell align="right">Actions</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {pageRows.map((p) => (
                  <TableRow key={p.id} hover>
                    <TableCell>{p.display_name ?? '—'}</TableCell>
                    <TableCell>{p.email ?? '—'}</TableCell>
                    <TableCell>{new Date(p.created_at).toLocaleDateString()}</TableCell>
                    <TableCell>
                      <Chip
                        size="small"
                        label={p.is_active ? 'Active' : 'Deactivated'}
                        color={p.is_active ? 'success' : 'error'}
                        variant="outlined"
                      />
                    </TableCell>
                    <TableCell align="right">
                      <Stack direction="row" gap={1} justifyContent="flex-end">
                        <Button size="small" onClick={() => viewPets(p)}>
                          Pets
                        </Button>
                        <Button
                          size="small"
                          variant={p.is_active ? 'outlined' : 'contained'}
                          color={p.is_active ? 'error' : 'primary'}
                          disabled={busyId === p.id}
                          onClick={() => toggle(p)}
                        >
                          {busyId === p.id
                            ? 'Working…'
                            : p.is_active
                              ? 'Deactivate'
                              : 'Activate'}
                        </Button>
                      </Stack>
                    </TableCell>
                  </TableRow>
                ))}
                {pageRows.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={5} align="center">
                      <Typography color="text.secondary" py={3}>
                        No users match this filter.
                      </Typography>
                    </TableCell>
                  </TableRow>
                )}
              </TableBody>
            </Table>
          </TableContainer>
        </Paper>
      )}

      <Stack alignItems="center" mt={2}>
        <Pagination count={pageCount} page={page} onChange={(_, v) => setPage(v)} />
      </Stack>

      <Dialog
        open={!!petsDialog}
        onClose={() => setPetsDialog(null)}
        fullWidth
        maxWidth="sm"
      >
        <DialogTitle>Pets of {petsDialog?.owner.display_name ?? 'user'}</DialogTitle>
        <DialogContent>
          {petsDialog && petsDialog.pets.length === 0 && (
            <Typography color="text.secondary">No pets registered.</Typography>
          )}
          {petsDialog?.pets.map((pet) => (
            <Stack key={pet.id} direction="row" justifyContent="space-between" py={1}>
              <Typography>
                {pet.name} <Typography component="span" color="text.secondary">({pet.species})</Typography>
              </Typography>
              <Typography variant="body2" color="text.secondary">
                added {new Date(pet.created_at).toLocaleDateString()}
              </Typography>
            </Stack>
          ))}
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setPetsDialog(null)}>Close</Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
