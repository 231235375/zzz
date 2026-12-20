'use client';

import IconButton from '@mui/material/IconButton';
import Tooltip from '@mui/material/Tooltip';
import { useColorScheme } from '@mui/material/styles';
import { Iconify } from 'src/components/iconify';

export function ColorSchemeToggle() {
  const { mode, setMode } = useColorScheme();

  const nextMode = mode === 'dark' ? 'light' : 'dark';

  return (
    <Tooltip title={nextMode === 'dark' ? 'Switch to dark mode' : 'Switch to light mode'}>
      <IconButton
        color="inherit"
        aria-label={nextMode === 'dark' ? 'Switch to dark mode' : 'Switch to light mode'}
        onClick={() => setMode(nextMode)}
      >
        <Iconify icon={nextMode === 'dark' ? 'solar:moon-bold' : 'solar:sun-bold'} />
      </IconButton>
    </Tooltip>
  );
}
