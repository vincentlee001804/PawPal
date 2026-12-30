import { useEffect, useMemo, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Stack,
  Typography,
} from '@mui/material';
import { LineChart, BarChart } from '@mui/x-charts';
import PeopleIcon from '@mui/icons-material/People';
import PetsIcon from '@mui/icons-material/Pets';
import StorefrontIcon from '@mui/icons-material/Storefront';
import PersonOffIcon from '@mui/icons-material/PersonOff';
import { supabase } from '../lib/supabase';

// FR-ADM-03/04/05: totals, registration trend line chart, popular-category
// bar chart, date filters (Today / 7 / 30 / This Month / All Time).
type RangeKey = 'today' | '7d' | '30d' | 'month' | 'all';

const RANGES: { key: RangeKey; label: string }[] = [
  { key: 'today', label: 'Today' },
  { key: '7d', label: '7 Days' },
  { key: '30d', label: '30 Days' },
  { key: 'month', label: 'This Month' },
  { key: 'all', label: 'All Time' },
];

function rangeStart(key: RangeKey): Date | null {
  const now = new Date();
  switch (key) {
    case 'today':
      return new Date(now.getFullYear(), now.getMonth(), now.getDate());
    case '7d':
      return new Date(now.getTime() - 7 * 86400_000);
    case '30d':
      return new Date(now.getTime() - 30 * 86400_000);
    case 'month':
      return new Date(now.getFullYear(), now.getMonth(), 1);
    case 'all':
      return null;
  }
}

export default function DashboardPage() {
  const [range, setRange] = useState<RangeKey>('30d');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [reload, setReload] = useState(0);
  const [registrations, setRegistrations] = useState<{ day: string; count: number }[]>([]);
  const [categoryCounts, setCategoryCounts] = useState<{ name: string; count: number }[]>([]);
  const [totals, setTotals] = useState({ users: 0, pets: 0, listings: 0, inactiveUsers: 0 });

  useEffect(() => {
    const load = async () => {
      setLoading(true);
      const since = rangeStart(range);
      const sinceIso = since ? since.toISOString() : '1970-01-01';

      const [profiles, pets, services] = await Promise.all([
        supabase
          .from('profiles')
          .select('created_at, is_active')
          .eq('role', 'owner')
          .gte('created_at', sinceIso),
        supabase.from('pets').select('id').gte('created_at', sinceIso),
        supabase.from('pet_services').select('category_id').gte('created_at', sinceIso),
      ]);

      const failed = profiles.error ?? pets.error ?? services.error;
      if (failed) {
        // Never render errored queries as zeros — show a failure instead.
        setError(failed.message);
        setLoading(false);
        return;
      }
      setError(null);

      // Registration trend bucketed by day.
      const buckets = new Map<string, number>();
      (profiles.data ?? []).forEach((p) => {
        // Bucket by local calendar day, not the UTC date string (FR-ADM-04).
        const d = new Date(p.created_at);
        const day = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
        buckets.set(day, (buckets.get(day) ?? 0) + 1);
      });
      setRegistrations(
        [...buckets.entries()]
          .sort((a, b) => a[0].localeCompare(b[0]))
          .map(([day, count]) => ({ day, count })),
      );

      setTotals({
        users: profiles.data?.length ?? 0,
        pets: pets.data?.length ?? 0,
        listings: services.data?.length ?? 0,
        inactiveUsers:
          profiles.data?.filter((p) => !p.is_active).length ?? 0,
      });

      // Popular categories over the same window.
      const categoryIds = (services.data ?? []).map((s) => s.category_id);
      if (categoryIds.length > 0) {
        const { data: cats, error: catsError } = await supabase
          .from('service_categories')
          .select('id, name');
        if (catsError) {
          setError(catsError.message);
          setLoading(false);
          return;
        }
        const names = new Map((cats ?? []).map((c) => [c.id, c.name]));
        const counts = new Map<string, number>();
        categoryIds.forEach((id) => {
          const name = names.get(id) ?? 'Unknown';
          counts.set(name, (counts.get(name) ?? 0) + 1);
        });
        setCategoryCounts(
          [...counts.entries()]
            .map(([name, count]) => ({ name, count }))
            .sort((a, b) => b.count - a.count),
        );
      } else {
        setCategoryCounts([]);
      }
      setLoading(false);
    };
    load();
  }, [range, reload]);

  const statCards = useMemo(
    () => [
      { label: 'Pet Owners', value: totals.users, icon: <PeopleIcon /> },
      { label: 'Pets', value: totals.pets, icon: <PetsIcon /> },
      { label: 'New Listings', value: totals.listings, icon: <StorefrontIcon /> },
      { label: 'Deactivated', value: totals.inactiveUsers, icon: <PersonOffIcon /> },
    ],
    [totals],
  );

  return (
    <Box>
      <Stack direction="row" alignItems="center" justifyContent="space-between" flexWrap="wrap" gap={2} mb={3}>
        <Typography variant="h5">Dashboard</Typography>
        <Stack direction="row" gap={1} flexWrap="wrap">
          {RANGES.map((r) => (
            <Chip
              key={r.key}
              label={r.label}
              onClick={() => setRange(r.key)}
              color={range === r.key ? 'primary' : 'default'}
              variant={range === r.key ? 'filled' : 'outlined'}
            />
          ))}
        </Stack>
      </Stack>

      {loading ? (
        <Box sx={{ display: 'grid', placeItems: 'center', py: 10 }}>
          <CircularProgress />
        </Box>
      ) : error ? (
        <Alert
          severity="error"
          sx={{ mb: 3 }}
          action={
            <Button color="inherit" size="small" onClick={() => setReload((n) => n + 1)}>
              Try again
            </Button>
          }
        >
          Dashboard data failed to load ({error}). The figures below would be
          wrong, so nothing is shown.
        </Alert>
      ) : (
        <>
          <Stack direction="row" gap={2} flexWrap="wrap" mb={3}>
            {statCards.map((s) => (
              <Card key={s.label} sx={{ minWidth: 200, flex: '1 1 200px' }}>
                <CardContent sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                  <Box sx={{ color: 'primary.main' }}>{s.icon}</Box>
                  <Box>
                    <Typography variant="h4">{s.value}</Typography>
                    <Typography variant="body2" color="text.secondary">
                      {s.label}
                    </Typography>
                  </Box>
                </CardContent>
              </Card>
            ))}
          </Stack>

          <Stack direction={{ xs: 'column', lg: 'row' }} gap={2}>
            <Card sx={{ flex: 1, minWidth: 0 }}>
              <CardContent>
                <Typography variant="h6" mb={2}>
                  Registration Trend
                </Typography>
                {registrations.length === 0 ? (
                  <Typography color="text.secondary">No registrations in this window.</Typography>
                ) : (
                  <LineChart
                    height={280}
                    series={[{ data: registrations.map((r) => r.count), label: 'Signups' }]}
                    xAxis={[{ data: registrations.map((r) => r.day), scaleType: 'band' }]}
                    yAxis={[{ tickMinStep: 1, valueFormatter: (v: number) => String(Math.round(v)) }]}
                  />
                )}
              </CardContent>
            </Card>
            <Card sx={{ flex: 1, minWidth: 0 }}>
              <CardContent>
                <Typography variant="h6" mb={2}>
                  Listings by Category
                </Typography>
                {categoryCounts.length === 0 ? (
                  <Typography color="text.secondary">No listings in this window.</Typography>
                ) : (
                  <BarChart
                    layout="horizontal"
                    height={280}
                    // Single series: the card title already names the metric, so
                    // a legend would only collide with the top bar.
                    slotProps={{ legend: { hidden: true } }}
                    // The left margin reserves room for the full category names;
                    // x-charts does not auto-grow it for band axes.
                    margin={{ top: 10, right: 24, bottom: 30, left: 210 }}
                    series={[{ data: categoryCounts.map((c) => c.count), label: 'Listings' }]}
                    xAxis={[{ tickMinStep: 1, valueFormatter: (v: number) => String(Math.round(v)) }]}
                    yAxis={[{
                      data: categoryCounts.map((c) => c.name),
                      scaleType: 'band',
                      tickLabelStyle: { fontSize: 11 },
                    }]}
                  />
                )}
              </CardContent>
            </Card>
          </Stack>
        </>
      )}
    </Box>
  );
}
