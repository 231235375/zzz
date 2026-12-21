import type { ButtonProps } from '@mui/material/Button';

import Button from '@mui/material/Button';
import { varAlpha } from 'minimal-shared/utils';

import { RouterLink } from 'src/routes/components';

import { CONFIG } from 'src/global-config';
import { useTranslate } from 'src/locales';

// ----------------------------------------------------------------------

export function SignInButton({ sx, ...other }: ButtonProps) {
  const { t } = useTranslate('common');

  return (
    <Button
      component={RouterLink}
      href={CONFIG.auth.redirectPath}
      variant="contained"
      sx={[
        (theme) => ({
          color: theme.vars.palette.primary.contrastText,
          background: `linear-gradient(135deg, ${theme.vars.palette.primary.main}, ${theme.vars.palette.primary.dark})`,
          border: '1px solid',
          borderColor: theme.vars.palette.primary.light,
          boxShadow: `0 4px 16px ${varAlpha(theme.vars.palette.primary.mainChannel, 0.28)}, inset 0 1px 0 ${varAlpha(theme.vars.palette.common.whiteChannel, 0.22)}`,
          transition: theme.transitions.create(['box-shadow', 'transform', 'filter']),
          '&:hover': {
            filter: 'brightness(1.08)',
            transform: 'translateY(-1px)',
            boxShadow: `0 7px 22px ${varAlpha(theme.vars.palette.primary.mainChannel, 0.38)}, inset 0 1px 0 ${varAlpha(theme.vars.palette.common.whiteChannel, 0.28)}`,
          },
        }),
        ...(Array.isArray(sx) ? sx : [sx]),
      ]}
      {...other}
    >
      {t('nav.signIn')}
    </Button>
  );
}
