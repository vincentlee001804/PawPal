import { useEffect, useState, type MouseEvent } from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import {
  AppBar,
  Badge,
  Box,
  Divider,
  Drawer,
  IconButton,
  List,
  ListItemButton,
  ListItemIcon,
  ListItemText,
  Menu,
  MenuItem,
  Toolbar,
  Tooltip,
  Typography,
  useMediaQuery,
  useTheme,
} from '@mui/material';
import DashboardIcon from '@mui/icons-material/Dashboard';
import PeopleIcon from '@mui/icons-material/People';
import StorefrontIcon from '@mui/icons-material/Storefront';
import CategoryIcon from '@mui/icons-material/Category';
import AssessmentIcon from '@mui/icons-material/Assessment';
import NotificationsIcon from '@mui/icons-material/Notifications';
import MenuIcon from '@mui/icons-material/Menu';
import LogoutIcon from '@mui/icons-material/Logout';
import PetsIcon from '@mui/icons-material/Pets';
import { supabase } from '../lib/supabase';
import { pawpalColors } from '../theme';

const NAV = [
  { to: '/dashboard', label: 'Dashboard', icon: <DashboardIcon /> },
  { to: '/users', label: 'Users', icon: <PeopleIcon /> },
  { to: '/listings', label: 'Listings', icon: <StorefrontIcon /> },
  { to: '/catalogues', label: 'Categories & Towns', icon: <CategoryIcon /> },
  { to: '/reports', label: 'Reports', icon: <AssessmentIcon /> },
];

type Notice = { id: string; title: string; description: string | null; created_at: string };

const DRAWER_WIDTH = 248;

export default function Layout() {
  const theme = useTheme();
  const isSmall = useMediaQuery(theme.breakpoints.down('md'));
  const [mobileOpen, setMobileOpen] = useState(false);
  const [notices, setNotices] = useState<Notice[]>([]);
  const [bellAnchor, setBellAnchor] = useState<HTMLElement | null>(null);
  // The badge counts notices newer than the last time the admin opened the
  // bell — a true "new for you" count, not the size of the recent list.
  const [lastSeenAt, setLastSeenAt] = useState<number>(() =>
    Number(sessionStorage.getItem('pawpal-admin-bell-seen') ?? 0),
  );
  const navigate = useNavigate();

  const openBell = (e: MouseEvent<HTMLElement>) => {
    setBellAnchor(e.currentTarget);
    loadNotices();
    const now = Date.now();
    sessionStorage.setItem('pawpal-admin-bell-seen', String(now));
    setLastSeenAt(now);
  };

  const unseenCount = notices.filter(
    (n) => new Date(n.created_at).getTime() > lastSeenAt,
  ).length;

  // FR-ADM-18/19: bell previews only, 7-day retention enforced server-side.
  const loadNotices = async () => {
    const { data } = await supabase
      .from('admin_notifications')
      .select('id, title, description, created_at')
      .order('created_at', { ascending: false })
      .limit(15);
    setNotices(data ?? []);
  };
  useEffect(() => {
    loadNotices();
    const t = setInterval(loadNotices, 60_000);
    return () => clearInterval(t);
  }, []);

  const drawer = (
    <Box sx={{ height: '100%', bgcolor: '#FFFFFF' }}>
      <Toolbar sx={{ gap: 1 }}>
        <Box
          sx={{
            width: 36,
            height: 36,
            borderRadius: '50%',
            bgcolor: pawpalColors.primary,
            display: 'grid',
            placeItems: 'center',
            color: '#fff',
          }}
        >
          <PetsIcon fontSize="small" />
        </Box>
        <Box>
          <Typography fontFamily="Quicksand" fontWeight={700} lineHeight={1.1}>
            PawPal
          </Typography>
          <Typography variant="caption" color="text.secondary">
            ADMIN PANEL
          </Typography>
        </Box>
      </Toolbar>
      <Divider />
      <List sx={{ px: 1.5 }}>
        {NAV.map((item) => (
          <ListItemButton
            key={item.to}
            component={NavLink}
            to={item.to}
            onClick={() => isSmall && setMobileOpen(false)}
            sx={{
              borderRadius: 999,
              mb: 0.5,
              '&.active': {
                bgcolor: pawpalColors.tertiary,
                color: pawpalColors.secondary,
                fontWeight: 700,
              },
            }}
          >
            <ListItemIcon sx={{ color: 'inherit', minWidth: 40 }}>{item.icon}</ListItemIcon>
            <ListItemText
              primary={item.label}
              primaryTypographyProps={{ fontWeight: 'inherit', fontSize: 14 }}
            />
          </ListItemButton>
        ))}
      </List>
    </Box>
  );

  return (
    <Box sx={{ display: 'flex', minHeight: '100vh', bgcolor: 'background.default' }}>
      <AppBar
        position="fixed"
        color="default"
        elevation={0}
        sx={{
          bgcolor: '#FFFFFF',
          borderBottom: `1px solid ${pawpalColors.tertiary}`,
          ml: { md: `${DRAWER_WIDTH}px` },
          width: { md: `calc(100% - ${DRAWER_WIDTH}px)` },
        }}
      >
        <Toolbar sx={{ gap: 1 }}>
          <IconButton
            edge="start"
            onClick={() => setMobileOpen(true)}
            sx={{ display: { md: 'none' } }}
            aria-label="Open navigation"
          >
            <MenuIcon />
          </IconButton>
          <Typography
            variant="h6"
            sx={{ flexGrow: 1, fontFamily: 'Quicksand', fontWeight: 700 }}
          >
            PawPal Admin
          </Typography>
          <Tooltip title="Notifications">
            <IconButton onClick={openBell}>
              <Badge badgeContent={unseenCount || null} color="primary">
                <NotificationsIcon />
              </Badge>
            </IconButton>
          </Tooltip>
          <Tooltip title="Log out">
            <IconButton
              onClick={async () => {
                await supabase.auth.signOut();
                navigate('/sign-in');
              }}
            >
              <LogoutIcon />
            </IconButton>
          </Tooltip>
        </Toolbar>
      </AppBar>

      <Menu
        anchorEl={bellAnchor}
        open={!!bellAnchor}
        onClose={() => setBellAnchor(null)}
        PaperProps={{ sx: { width: 340, borderRadius: 2, mt: 1 } }}
      >
        <MenuItem disabled>
          <Typography variant="subtitle2">Notifications (last 7 days)</Typography>
        </MenuItem>
        {notices.length === 0 && (
          <MenuItem disabled>No new activity</MenuItem>
        )}
        {notices.map((n) => (
          <MenuItem key={n.id} sx={{ whiteSpace: 'normal', alignItems: 'flex-start' }}>
            <Box>
              <Typography variant="body2" fontWeight={700}>
                {n.title}
              </Typography>
              <Typography variant="body2" color="text.secondary">
                {n.description}
              </Typography>
              <Typography variant="caption" color="text.secondary">
                {new Date(n.created_at).toLocaleString()}
              </Typography>
            </Box>
          </MenuItem>
        ))}
      </Menu>

      {/* FR-ADM-01: collapsible navigation on small screens. */}
      <Box component="nav" sx={{ width: { md: DRAWER_WIDTH }, flexShrink: { md: 0 } }}>
        <Drawer
          variant="temporary"
          open={mobileOpen}
          onClose={() => setMobileOpen(false)}
          ModalProps={{ keepMounted: true }}
          sx={{
            display: { xs: 'block', md: 'none' },
            '& .MuiDrawer-paper': { width: DRAWER_WIDTH },
          }}
        >
          {drawer}
        </Drawer>
        <Drawer
          variant="permanent"
          open
          sx={{
            display: { xs: 'none', md: 'block' },
            '& .MuiDrawer-paper': { width: DRAWER_WIDTH, boxShadow: 'none', borderRight: `1px solid ${pawpalColors.tertiary}` },
          }}
        >
          {drawer}
        </Drawer>
      </Box>

      <Box
        component="main"
        sx={{
          flexGrow: 1,
          width: { md: `calc(100% - ${DRAWER_WIDTH}px)` },
          minWidth: 0,
          p: { xs: 2, md: 3 },
          mt: '64px',
        }}
      >
        <Outlet />
      </Box>
    </Box>
  );
}
