import { createTheme } from '@mui/material/styles';
import type { PaletteOptions, ThemeOptions } from '@mui/material/styles';

// PawPal warm palette from docs/STYLE.md §1 (light tokens). The admin panel
// ships light-only in MVP; text uses `onSurface` (dark plum), never black.
export const pawpalColors = {
  primary: '#E57C58',
  primaryStrong: '#BF4F34',
  secondary: '#6B3A43',
  tertiary: '#FCD9CC',
  surfacePeach: '#FDE8E1',
  background: '#FFF9F6',
  onSurface: '#542B32',
  outline: '#755E57',
  success: '#6DA073',
  successStrong: '#3E7344',
  warning: '#EBA846',
  warningStrong: '#8A5A10',
  error: '#D65A5A',
  errorStrong: '#A83838',
};

const palette: PaletteOptions = {
  mode: 'light',
  background: { default: pawpalColors.background, paper: '#FFFFFF' },
  primary: {
    main: pawpalColors.primaryStrong, // filled CTAs need the AA-strong shade
    light: pawpalColors.primary,
    dark: '#A8432A',
    contrastText: '#FFFFFF',
  },
  secondary: { main: pawpalColors.secondary, contrastText: '#FFFFFF' },
  text: {
    primary: pawpalColors.onSurface,
    secondary: pawpalColors.outline,
  },
  success: { main: pawpalColors.successStrong, light: pawpalColors.success },
  warning: { main: pawpalColors.warningStrong, light: pawpalColors.warning },
  error: { main: pawpalColors.errorStrong, light: pawpalColors.error },
  divider: pawpalColors.tertiary,
};

export const theme: ThemeOptions = createTheme({
  palette,
  shape: { borderRadius: 12 },
  typography: {
    fontFamily: '"Nunito Sans", sans-serif',
    h4: { fontFamily: '"Quicksand", sans-serif', fontWeight: 700 },
    h5: { fontFamily: '"Quicksand", sans-serif', fontWeight: 700 },
    h6: { fontFamily: '"Quicksand", sans-serif', fontWeight: 600 },
    subtitle1: { fontFamily: '"Quicksand", sans-serif', fontWeight: 600 },
    button: { textTransform: 'none', fontWeight: 700 },
  },
  components: {
    MuiButton: {
      styleOverrides: {
        root: { borderRadius: 999, height: 44, paddingInline: 20 },
      },
    },
    MuiCard: {
      styleOverrides: {
        root: {
          borderRadius: 24,
          boxShadow:
            '0 8px 24px -4px rgba(107,58,67,.08), 0 2px 6px rgba(107,58,67,.04)',
        },
      },
    },
    MuiTextField: {
      defaultProps: { size: 'small' },
    },
    MuiChip: {
      styleOverrides: {
        root: { borderRadius: 999, fontWeight: 700 },
      },
    },
  },
});
