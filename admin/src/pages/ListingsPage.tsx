import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Checkbox,
  Chip,
  CircularProgress,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  FormControl,
  FormControlLabel,
  IconButton,
  InputLabel,
  MenuItem,
  Pagination,
  Paper,
  Select,
  Stack,
  Switch,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  TextField,
  Tooltip,
  Typography,
} from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import DeleteIcon from '@mui/icons-material/Delete';
import EditIcon from '@mui/icons-material/Edit';
import VisibilityIcon from '@mui/icons-material/Visibility';
import VisibilityOffIcon from '@mui/icons-material/VisibilityOff';
import { supabase } from '../lib/supabase';
import { friendlyError } from '../lib/errors';

// FR-ADM-09/10/11: listings add/edit/delete/deactivate. Inactive listings
// are hidden from the mobile app's Explore (RLS is_active = true).
type Category = { id: number; name: string };
type Town = { id: number; town: string };

type Listing = {
  id: string;
  name: string;
  address: string;
  phone: string | null;
  whatsapp: string | null;
  hours: string | null;
  description: string | null;
  website_url: string | null;
  social_url: string | null;
  latitude: number | null;
  longitude: number | null;
  is_recommended: boolean;
  is_active: boolean;
  category_id: number;
  location_id: number;
  service_categories: { name: string } | null;
  locations: { town: string } | null;
};

const EMPTY: Omit<Listing, 'service_categories' | 'locations'> = {
  id: '',
  name: '',
  address: '',
  phone: null,
  whatsapp: null,
  hours: null,
  description: null,
  website_url: null,
  social_url: null,
  latitude: null,
  longitude: null,
  is_recommended: false,
  is_active: true,
  category_id: 0,
  location_id: 0,
};

const PAGE_SIZE = 10;

export default function ListingsPage() {
  const [listings, setListings] = useState<Listing[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [towns, setTowns] = useState<Town[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const [showInactive, setShowInactive] = useState(true);
  const [editing, setEditing] = useState<Partial<Listing> | null>(null);
  const [dialogError, setDialogError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [confirmDelete, setConfirmDelete] = useState<Listing | null>(null);

  const load = async () => {
    setLoading(true);
    setError(null);
    const [svc, cats, locs] = await Promise.all([
      supabase
        .from('pet_services')
        .select('*, service_categories(name), locations(town)')
        .order('name'),
      supabase.from('service_categories').select('id, name').order('sort_order'),
      supabase.from('locations').select('id, town').order('town'),
    ]);
    if (svc.error) setError(friendlyError(svc.error));
    setListings((svc.data as Listing[] | null) ?? []);
    setCategories((cats.data as Category[] | null) ?? []);
    setTowns((locs.data as Town[] | null) ?? []);
    setLoading(false);
  };
  useEffect(() => {
    load();
  }, []);

  const filtered = listings.filter((l) => {
    if (!showInactive && !l.is_active) return false;
    const q = query.trim().toLowerCase();
    return (
      !q ||
      l.name.toLowerCase().includes(q) ||
      l.address.toLowerCase().includes(q) ||
      (l.service_categories?.name ?? '').toLowerCase().includes(q)
    );
  });
  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageRows = filtered.slice((safePage - 1) * PAGE_SIZE, safePage * PAGE_SIZE);

  const openEditor = (item: Partial<Listing>) => {
    setError(null);
    setNotice(null);
    setDialogError(null);
    setEditing(item);
  };

  const save = async () => {
    if (!editing || saving) return;
    setDialogError(null);
    const row = {
      name: editing.name?.trim(),
      address: editing.address?.trim(),
      phone: editing.phone?.trim() || null,
      whatsapp: editing.whatsapp?.trim() || null,
      hours: editing.hours?.trim() || null,
      description: editing.description?.trim() || null,
      website_url: editing.website_url?.trim() || null,
      social_url: editing.social_url?.trim() || null,
      latitude: editing.latitude ?? null,
      longitude: editing.longitude ?? null,
      is_recommended: editing.is_recommended ?? false,
      is_active: editing.is_active ?? true,
      category_id: editing.category_id || null,
      location_id: editing.location_id || null,
    };
    if (!row.name || !row.address || !row.category_id || !row.location_id) {
      setDialogError('Name, category, town and address are required.');
      return;
    }
    setSaving(true);
    try {
      const result = editing.id
        ? await supabase.from('pet_services').update(row).eq('id', editing.id)
        : await supabase.from('pet_services').insert(row);
      if (result.error) {
        setDialogError(friendlyError(result.error));
        return;
      }
      setDialogError(null);
      setNotice(editing.id ? 'Listing updated.' : 'Listing added.');
      setEditing(null);
      await load();
    } finally {
      setSaving(false);
    }
  };

  const toggleActive = async (l: Listing) => {
    setError(null);
    setNotice(null);
    const { error: updateError } = await supabase
      .from('pet_services')
      .update({ is_active: !l.is_active })
      .eq('id', l.id);
    if (updateError) {
      setError(friendlyError(updateError));
      return;
    }
    setNotice(l.is_active ? 'Listing hidden from Explore.' : 'Listing visible in Explore.');
    await load();
  };

  const remove = async () => {
    if (!confirmDelete) return;
    const { error: delError } = await supabase
      .from('pet_services')
      .delete()
      .eq('id', confirmDelete.id);
    setError(delError ? friendlyError(delError) : null);
    setNotice(delError ? null : 'Listing deleted.');
    setConfirmDelete(null);
    await load();
  };

  const field = (
    label: string,
    key: keyof typeof EMPTY,
    props: { type?: string; multiline?: boolean; minRows?: number } = {},
  ) => (
    <TextField
      label={label}
      fullWidth
      value={editing?.[key] ?? ''}
      onChange={(e) => {
        const value = e.target.value;
        setEditing({
          ...editing,
          [key]: props.type === 'number' ? (value === '' ? null : Number(value)) : value,
        });
      }}
      {...props}
    />
  );

  return (
    <Box>
      <Stack direction="row" alignItems="center" justifyContent="space-between" flexWrap="wrap" gap={2} mb={3}>
        <Typography variant="h5">Service Listings</Typography>
        <Button variant="contained" startIcon={<AddIcon />} onClick={() => openEditor({ ...EMPTY })}>
          Add Listing
        </Button>
      </Stack>

      {error && <Alert severity="error" sx={{ mb: 2 }}>{error}</Alert>}
      {notice && (
        <Alert severity="success" sx={{ mb: 2 }} onClose={() => setNotice(null)}>
          {notice}
        </Alert>
      )}

      <Stack direction="row" gap={2} flexWrap="wrap" mb={2}>
        <TextField
          label="Search listings"
          value={query}
          onChange={(e) => {
            setQuery(e.target.value);
            setPage(1);
          }}
          sx={{ minWidth: 260 }}
        />
        <FormControlLabel
          control={
            <Switch
              checked={showInactive}
              onChange={(e) => {
                setShowInactive(e.target.checked);
                setPage(1);
              }}
            />
          }
          label="Show hidden listings"
        />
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
                  <TableCell>Category</TableCell>
                  <TableCell>Town</TableCell>
                  <TableCell>Visibility</TableCell>
                  <TableCell align="right">Actions</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {pageRows.map((l) => (
                  <TableRow key={l.id} hover>
                    <TableCell>
                      {l.name}
                      {l.is_recommended && (
                        <Chip size="small" label="Recommended" sx={{ ml: 1 }} color="primary" variant="outlined" />
                      )}
                    </TableCell>
                    <TableCell>{l.service_categories?.name ?? '—'}</TableCell>
                    <TableCell>{l.locations?.town ?? '—'}</TableCell>
                    <TableCell>
                      <Chip
                        size="small"
                        label={l.is_active ? 'Visible' : 'Hidden'}
                        color={l.is_active ? 'success' : 'default'}
                        variant="outlined"
                      />
                    </TableCell>
                    <TableCell align="right">
                      <Stack direction="row" gap={0.5} justifyContent="flex-end">
                        <Tooltip title="Edit">
                          <IconButton
                            size="small"
                            aria-label={`Edit ${l.name}`}
                            onClick={() => openEditor(l)}
                          >
                            <EditIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                        <Tooltip title={l.is_active ? 'Hide from Explore' : 'Show in Explore'}>
                          <IconButton
                            size="small"
                            aria-label={l.is_active ? `Hide ${l.name}` : `Show ${l.name}`}
                            onClick={() => toggleActive(l)}
                          >
                            {l.is_active ? <VisibilityOffIcon fontSize="small" /> : <VisibilityIcon fontSize="small" />}
                          </IconButton>
                        </Tooltip>
                        <Tooltip title="Delete">
                          <IconButton
                            size="small"
                            color="error"
                            aria-label={`Delete ${l.name}`}
                            onClick={() => setConfirmDelete(l)}
                          >
                            <DeleteIcon fontSize="small" />
                          </IconButton>
                        </Tooltip>
                      </Stack>
                    </TableCell>
                  </TableRow>
                ))}
                {pageRows.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={5} align="center">
                      <Typography color="text.secondary" py={3}>
                        No listings match this filter.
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
        <Pagination count={pageCount} page={safePage} onChange={(_, v) => setPage(v)} />
      </Stack>

      {/* Add / edit dialog */}
      <Dialog open={!!editing} onClose={() => !saving && setEditing(null)} fullWidth maxWidth="md">
        <DialogTitle>{editing?.id ? 'Edit Listing' : 'Add Listing'}</DialogTitle>
        <DialogContent>
          {dialogError && (
            <Alert severity="error" sx={{ mb: 2 }} role="alert">
              {dialogError}
            </Alert>
          )}
          <Stack spacing={2} mt={1}>
            <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2}>
              <FormControl fullWidth required>
                <InputLabel>Category</InputLabel>
                <Select
                  value={editing?.category_id || ''}
                  label="Category"
                  onChange={(e) => setEditing({ ...editing, category_id: Number(e.target.value) })}
                >
                  {categories.map((c) => (
                    <MenuItem key={c.id} value={c.id}>{c.name}</MenuItem>
                  ))}
                </Select>
              </FormControl>
              <FormControl fullWidth required>
                <InputLabel>Town</InputLabel>
                <Select
                  value={editing?.location_id || ''}
                  label="Town"
                  onChange={(e) => setEditing({ ...editing, location_id: Number(e.target.value) })}
                >
                  {towns.map((t) => (
                    <MenuItem key={t.id} value={t.id}>{t.town}</MenuItem>
                  ))}
                </Select>
              </FormControl>
            </Stack>
            {field('Name (required)', 'name')}
            {field('Address (required)', 'address')}
            <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2}>
              {field('Phone', 'phone')}
              {field('WhatsApp', 'whatsapp')}
            </Stack>
            {field('Opening hours', 'hours')}
            {field('Description', 'description', { multiline: true, minRows: 2 })}
            <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2}>
              {field('Website URL', 'website_url')}
              {field('Social URL', 'social_url')}
            </Stack>
            <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2}>
              {field('Latitude', 'latitude', { type: 'number' })}
              {field('Longitude', 'longitude', { type: 'number' })}
            </Stack>
            <Stack direction="row" gap={3}>
              <FormControlLabel
                control={
                  <Checkbox
                    checked={editing?.is_recommended ?? false}
                    onChange={(e) => setEditing({ ...editing, is_recommended: e.target.checked })}
                  />
                }
                label="Admin-recommended"
              />
              <FormControlLabel
                control={
                  <Checkbox
                    checked={editing?.is_active ?? true}
                    onChange={(e) => setEditing({ ...editing, is_active: e.target.checked })}
                  />
                }
                label="Visible in Explore"
              />
            </Stack>
          </Stack>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setEditing(null)} disabled={saving}>Cancel</Button>
          <Button variant="contained" onClick={save} disabled={saving}>
            {saving ? 'Saving…' : editing?.id ? 'Save' : 'Add Listing'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Delete confirmation */}
      <Dialog open={!!confirmDelete} onClose={() => setConfirmDelete(null)}>
        <DialogTitle>Delete listing?</DialogTitle>
        <DialogContent>
          <Typography>
            “{confirmDelete?.name}” will be permanently removed from the directory.
          </Typography>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setConfirmDelete(null)}>Cancel</Button>
          <Button color="error" variant="contained" onClick={remove}>
            Delete
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
