import React from 'react';
import ReactDOM from 'react-dom/client';
import { Box, Card, CardContent, ThemeProvider, CssBaseline, Typography } from '@mui/material';
import { BrowserRouter } from 'react-router-dom';
import App from './App';
import { theme } from './theme';
import { configError } from './lib/supabase';

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <ThemeProvider theme={theme}>
      <CssBaseline />
      {configError ? (
        <Box sx={{ minHeight: '100vh', display: 'grid', placeItems: 'center', p: 2 }}>
          <Card sx={{ maxWidth: 480 }}>
            <CardContent sx={{ p: 4 }}>
              <Typography variant="h5" mb={1.5}>
                PawPal Admin is not configured
              </Typography>
              <Typography color="text.secondary">{configError}</Typography>
            </CardContent>
          </Card>
        </Box>
      ) : (
        <BrowserRouter>
          <App />
        </BrowserRouter>
      )}
    </ThemeProvider>
  </React.StrictMode>,
);
