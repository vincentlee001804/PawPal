import { useRef, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  CircularProgress,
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
  const [generating, setGenerating] = useState(false);
  const [exporting, setExporting] = useState(false);
  const requestSeq = useRef(0);

  const def = REPORTS.find((r) => r.key === report)!;
  const busy = generating || exporting;

  // Date bounds use the browser's LOCAL calendar days (UTC+8 in Malaysia), not
  // UTC midnight — previously From=To=D excluded local 00:00–07:59 rows and
  // included next-day 00:00–07:59 rows. Postgres date columns take 'YYYY-MM-DD'.
  const fetchRows = async (key: ReportKey) => {
    const d = REPORTS.find((r) => r.key === key)!;
    let query = supabase
      .from(d.table)
      .select(d.columns.join(','))
      .abortSignal(AbortSignal.timeout(20_000));
    const isTimestamp = d.dateColumn === 'created_at';
    if (from) {
      query = query.gte(
        d.dateColumn,
        isTimestamp ? new Date(`${from}T00:00:00`).toISOString() : from,
      );
    }
    if (to) {
      query = query.lte(
        d.dateColumn,
        isTimestamp
          ? new Date(`${to}T23:59:59.999`).toISOString()
          : to,
      );
    }
    const { data, error: qError } = await query.order(d.dateColumn, { ascending: false });
    if (qError) throw new Error(qError.message);
    return (data ?? []) as unknown as Record<string, unknown>[];
  };

  const invalidatePending = () => {
    requestSeq.current += 1;
    setGenerating(false);
    setGenerated(false);
  };

  // Export filenames carry the date range so a downloaded file can never be
  // mistaken for a different range's data.
  const rangeSuffix = [from || 'all', to || 'all'].join('_');

  const generate = async () => {
    const seq = ++requestSeq.current;
    setError(null);
    setGenerating(true);
    try {
      const result = await fetchRows(report);
      if (seq !== requestSeq.current) return; // ignore stale response
      setRows(result);
      setGenerated(true);
    } catch (e) {
      if (seq !== requestSeq.current) return;
      setError(friendlyError(e));
    } finally {
      if (seq === requestSeq.current) setGenerating(false);
    }
  };

  const exportCsv = async (key: ReportKey | 'combined') => {
    if (busy) return;
    setError(null);
    setExporting(true);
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
    } finally {
      setExporting(false);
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
          onChange={(e) => { setReport(e.target.value as ReportKey); invalidatePending(); }}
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
          onChange={(e) => { setFrom(e.target.value); invalidatePending(); }}
          InputLabelProps={{ shrink: true }}
        />
        <TextField
          label="To"
          type="date"
          value={to}
          onChange={(e) => { setTo(e.target.value); invalidatePending(); }}
          InputLabelProps={{ shrink: true }}
        />
        <Button variant="contained" onClick={generate} disabled={busy}>
          {generating ? 'Generating…' : 'Generate'}
        </Button>
        <Button variant="outlined" startIcon={<DownloadIcon />} onClick={() => exportCsv(report)} disabled={busy}>
          Export CSV
        </Button>
        <Button variant="outlined" startIcon={<DownloadIcon />} onClick={() => exportCsv('combined')} disabled={busy}>
          Export All (Combined)
        </Button>
      </Stack>

      {generating && (
        <Stack direction="row" alignItems="center" gap={1.5} mb={2}>
          <CircularProgress size={20} />
          <Typography variant="body2" color="text.secondary">
            Generating preview…
          </Typography>
        </Stack>
      )}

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
