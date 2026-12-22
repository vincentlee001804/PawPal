import { useState } from 'react';
import {
  Alert,
  Box,
  Button,
  MenuItem,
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
import DownloadIcon from '@mui/icons-material/Download';
import { supabase } from '../lib/supabase';
import { friendlyError } from '../lib/errors';

// FR-ADM-15/16: reports with date-range filter, individual or combined
// CSV export. Aggregates are computed client-side from admin-readable
// tables; CSV generation happens in the browser (no server dependency).
type ReportKey = 'registrations' | 'pets' | 'listings' | 'appointments' | 'vaccinations';

const REPORTS: { key: ReportKey; label: string; table: string; columns: string[]; dateColumn: string }[] = [
  { key: 'registrations', label: 'User Registrations', table: 'profiles', columns: ['display_name', 'email', 'is_active', 'created_at'], dateColumn: 'created_at' },
  { key: 'pets', label: 'Registered Pets', table: 'pets', columns: ['name', 'species', 'breed', 'created_at'], dateColumn: 'created_at' },
  { key: 'listings', label: 'Service Listings', table: 'pet_services', columns: ['name', 'address', 'phone', 'is_active', 'created_at'], dateColumn: 'created_at' },
  { key: 'appointments', label: 'Appointments', table: 'appointments', columns: ['clinic_name', 'appointment_date', 'purpose', 'status'], dateColumn: 'appointment_date' },
  { key: 'vaccinations', label: 'Vaccinations', table: 'vaccination_records', columns: ['vaccine_name', 'vaccination_date', 'next_vaccination_date'], dateColumn: 'vaccination_date' },
];

function toCsv(headers: string[], rows: unknown[][]): string {
  const cell = (v: unknown) => {
    const s = v == null ? '' : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  return [headers, ...rows].map((r) => r.map(cell).join(',')).join('\n');
}

function download(filename: string, content: string) {
  const blob = new Blob([content], { type: 'text/csv;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

export default function ReportsPage() {
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [report, setReport] = useState<ReportKey>('registrations');
  const [rows, setRows] = useState<Record<string, unknown>[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [generated, setGenerated] = useState(false);

  const def = REPORTS.find((r) => r.key === report)!;

  const fetchRows = async (key: ReportKey) => {
    const d = REPORTS.find((r) => r.key === key)!;
    let query = supabase.from(d.table).select(d.columns.join(','));
    // Date filters apply to the report's own visible date column (FR-ADM-15).
    if (from) query = query.gte(d.dateColumn, new Date(from).toISOString());
    // Date-only upper bound: include the whole "to" day.
    if (to) query = query.lte(d.dateColumn, `${to}T23:59:59.999Z`);
    const { data, error: qError } = await query.order(d.dateColumn, { ascending: false });
    if (qError) throw new Error(qError.message);
    return (data ?? []) as unknown as Record<string, unknown>[];
  };

  // Export filenames carry the date range so a downloaded file can never be
  // mistaken for a different range's data.
  const rangeSuffix = [from || 'all', to || 'all'].join('_');

  const generate = async () => {
    setError(null);
    setGenerated(false);
    try {
      setRows(await fetchRows(report));
      setGenerated(true);
    } catch (e) {
      setError(friendlyError(e));
    }
  };

  const exportCsv = async (key: ReportKey | 'combined') => {
    setError(null);
    try {
      if (key === 'combined') {
        const sections: string[] = [];
        for (const d of REPORTS) {
          const data = await fetchRows(d.key);
          sections.push(
            `# ${d.label} (${data.length} rows)`,
            toCsv(d.columns, data.map((r) => d.columns.map((c) => r[c]))),
          );
        }
        download(`pawpal-report-combined-${rangeSuffix}.csv`, sections.join('\n\n'));
      } else {
        const d = REPORTS.find((r) => r.key === key)!;
        // Always fetch fresh — never reuse the on-screen rows, which may be
        // stale if the date range changed after Generate.
        const data = await fetchRows(key);
        download(
          `pawpal-${key}-${rangeSuffix}.csv`,
          toCsv(d.columns, data.map((r) => d.columns.map((c) => r[c]))),
        );
      }
    } catch (e) {
      setError(friendlyError(e));
    }
  };

  return (
    <Box>
      <Typography variant="h5" mb={3}>
        Reports
      </Typography>
      {error && <Alert severity="error" sx={{ mb: 2 }}>{error}</Alert>}

      <Stack direction={{ xs: 'column', sm: 'row' }} gap={2} flexWrap="wrap" mb={3}>
        <TextField
          select
          label="Report"
          value={report}
          onChange={(e) => { setReport(e.target.value as ReportKey); setGenerated(false); }}
          sx={{ minWidth: 240 }}
        >
          {REPORTS.map((r) => (
            <MenuItem key={r.key} value={r.key}>{r.label}</MenuItem>
          ))}
        </TextField>
        <TextField
          label="From"
          type="date"
          value={from}
          onChange={(e) => setFrom(e.target.value)}
          InputLabelProps={{ shrink: true }}
        />
        <TextField
          label="To"
          type="date"
          value={to}
          onChange={(e) => setTo(e.target.value)}
          InputLabelProps={{ shrink: true }}
        />
        <Button variant="contained" onClick={generate}>
          Generate
        </Button>
        <Button variant="outlined" startIcon={<DownloadIcon />} onClick={() => exportCsv(report)}>
          Export CSV
        </Button>
        <Button variant="outlined" startIcon={<DownloadIcon />} onClick={() => exportCsv('combined')}>
          Export All (Combined)
        </Button>
      </Stack>

      {generated && (
        <Paper sx={{ borderRadius: 3, overflow: 'hidden' }}>
          <TableContainer>
            <Table size="small">
              <TableHead>
                <TableRow>
                  {def.columns.map((c) => (
                    <TableCell key={c} sx={{ textTransform: 'capitalize' }}>
                      {c.replace(/_/g, ' ')}
                    </TableCell>
                  ))}
                </TableRow>
              </TableHead>
              <TableBody>
                {rows.slice(0, 50).map((row, i) => (
                  <TableRow key={i} hover>
                    {def.columns.map((c) => (
                      <TableCell key={c}>
                        {row[c] == null ? '—' : String(row[c])}
                      </TableCell>
                    ))}
                  </TableRow>
                ))}
                {rows.length === 0 && (
                  <TableRow>
                    <TableCell colSpan={def.columns.length} align="center">
                      <Typography color="text.secondary" py={3}>
                        No rows in this date range.
                      </Typography>
                    </TableCell>
                  </TableRow>
                )}
              </TableBody>
            </Table>
          </TableContainer>
          {rows.length > 50 && (
            <Typography variant="body2" color="text.secondary" p={2}>
              Showing 50 of {rows.length} rows — export the CSV for the full set.
            </Typography>
          )}
        </Paper>
      )}
    </Box>
  );
}
