'use client';

import Tooltip from '@mui/material/Tooltip';
import SvgIcon from '@mui/material/SvgIcon';
import IconButton from '@mui/material/IconButton';
import { useColorScheme } from '@mui/material/styles';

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
        <SvgIcon>
          {nextMode === 'dark' ? (
            <path d="M9.37 5.51A7 7 0 0 0 18.49 14.63 8 8 0 1 1 9.37 5.51Z" />
          ) : (
            <path d="M12 3v2m0 14v2M3 12h2m14 0h2M5.64 5.64l1.42 1.42m9.88 9.88 1.42 1.42m0-12.72-1.42 1.42m-9.88 9.88-1.42 1.42M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8Z" />
          )}
        </SvgIcon>
      </IconButton>
    </Tooltip>
  );
}
