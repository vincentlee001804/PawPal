import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Chip,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  IconButton,
  Paper,
  Stack,
  Tab,
  Tabs,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  TextField,
  Typography,
} from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import DeleteIcon from '@mui/icons-material/Delete';
import { supabase } from '../lib/supabase';
import { friendlyError } from '../lib/errors';

// FR-ADM-12/13/14: categories + locations management with dependency
// protection — deletion of a row in use fails on the foreign key, and the
// UI surfaces that as "in use by N listings" instead of a raw error.
type Row = { id: number; name?: string; town?: string; is_active: boolean };

export default function CataloguesPage() {
  const [tab, setTab] = useState(0);
  const [rows, setRows] = useState<Row[]>([]);
  const [usage, setUsage] = useState<Map<number, number>>(new Map());
  const [newName, setNewName] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [confirming, setConfirming] = useState<Row | null>(null);

  const table = tab === 0 ? 'service_categories' : 'locations';
  const labelField = tab === 0 ? 'name' : 'town';
  const fkColumn = tab === 0 ? 'category_id' : 'location_id';

  const load = async () => {
    setError(null);
    const [{ data: catRows, error: loadError }, { data: services }] = await Promise.all([
      supabase
        .from(table)
        .select(tab === 0 ? 'id, name, is_active' : 'id, town, is_active')
        .order(labelField),
      supabase.from('pet_services').select(fkColumn),
    ]);
    if (loadError) setError(friendlyError(loadError));
    setRows((catRows as Row[] | null) ?? []);
    const counts = new Map<number, number>();
    (services ?? []).forEach((s: Record<string, number>) => {
      counts.set(s[fkColumn], (counts.get(s[fkColumn]) ?? 0) + 1);
    });
    setUsage(counts);
  };
  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [tab]);

  const add = async () => {
    const value = newName.trim();
    if (!value) return;
    setError(null);
    const { error: addError } = await supabase
      .from(table)
      .insert({ [labelField]: value } as Record<string, string>);
    if (addError) {
      setError(addError.message.includes('duplicate')
        ? `“${value}” already exists.`
        : friendlyError(addError));
      return;
    }
    setNotice(`“${value}” added.`);
    setNewName('');
    await load();
  };

  const toggle = async (row: Row) => {
    setError(null);
    setNotice(null);
    const { error: updateError } = await supabase
      .from(table)
      .update({ is_active: !row.is_active })
      .eq('id', row.id);
    if (updateError) {
      setError(friendlyError(updateError));
      return;
    }
    setNotice(`“${row.name ?? row.town}” ${row.is_active ? 'hidden' : 'restored'}.`);
    await load();
  };

  const remove = async (row: Row) => {
    setError(null);
    setNotice(null);
    const { error: delError } = await supabase.from(table).delete().eq('id', row.id);
    if (delError) {
      // FK violation = listings still reference this row (FR-ADM-12/13).
      setError(
        delError.code === '23503'
          ? `“${row.name ?? row.town}” is in use by ${usage.get(row.id) ?? 0} listing(s) — reassign or hide it instead.`
          : friendlyError(delError),
      );
      return;
    }
    setNotice(`“${row.name ?? row.town}” deleted.`);
    await load();
  };

  return (
    <Box>
      <Typography variant="h5" mb={2}>
        Categories & Towns
      </Typography>
      <Tabs value={tab} onChange={(_, v) => { setTab(v); setError(null); setNotice(null); }} sx={{ mb: 3 }}>
        <Tab label="Service Categories" />
        <Tab label="Sarawak Towns" />
      </Tabs>

      {error && <Alert severity="error" sx={{ mb: 2 }}>{error}</Alert>}
      {notice && (
        <Alert severity="success" sx={{ mb: 2 }} onClose={() => setNotice(null)}>
          {notice}
        </Alert>
      )}

      <Stack direction="row" gap={1} mb={2}>
        <TextField
          label={tab === 0 ? 'New category name' : 'New town name'}
          value={newName}
          onChange={(e) => setNewName(e.target.value)}
          onKeyDown={(e) => e.key === 'Enter' && add()}
          sx={{ minWidth: 280 }}
        />
        <Button variant="contained" startIcon={<AddIcon />} onClick={add}>
          Add
        </Button>
      </Stack>

      <Paper sx={{ borderRadius: 3, overflow: 'hidden' }}>
        <TableContainer>
          <Table>
            <TableHead>
              <TableRow>
                <TableCell>Name</TableCell>
                <TableCell>Listings</TableCell>
                <TableCell>Status</TableCell>
                <TableCell align="right">Actions</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {rows.map((row) => {
                const name = row.name ?? row.town ?? '';
                return (
                  <TableRow key={row.id} hover>
                    <TableCell>{name}</TableCell>
                    <TableCell>{usage.get(row.id) ?? 0}</TableCell>
                    <TableCell>
                      <Chip
                        size="small"
                        label={row.is_active ? 'Active' : 'Hidden'}
                        color={row.is_active ? 'success' : 'default'}
                        variant="outlined"
                      />
                    </TableCell>
                    <TableCell align="right">
                      <Stack direction="row" gap={1} justifyContent="flex-end">
                        <Button size="small" onClick={() => toggle(row)}>
                          {row.is_active ? 'Hide' : 'Restore'}
                        </Button>
                        <IconButton
                          size="small"
                          color="error"
                          aria-label={`Delete ${name}`}
                          onClick={() => setConfirming(row)}
                        >
                          <DeleteIcon fontSize="small" />
                        </IconButton>
                      </Stack>
                    </TableCell>
                  </TableRow>
                );
              })}
            </TableBody>
          </Table>
        </TableContainer>
      </Paper>

      <Dialog
        open={!!confirming}
        onClose={() => setConfirming(null)}
        fullWidth
        maxWidth="xs"
      >
        <DialogTitle>Delete “{confirming?.name ?? confirming?.town}”?</DialogTitle>
        <DialogContent>
          This permanently deletes it. If listings still use it, deletion will be
          blocked and you will be told how many.
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setConfirming(null)}>Cancel</Button>
          <Button
            variant="contained"
            color="error"
            onClick={() => {
              const target = confirming;
              setConfirming(null);
              if (target) remove(target);
            }}
          >
            Delete
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
