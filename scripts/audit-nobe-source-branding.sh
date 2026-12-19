#!/usr/bin/env bash
set -euo pipefail

# Scan first-party application and crate source for legacy Hook branding.
# Generic programming terms such as React "hooks" and hook-form are intentional
# and are not considered product-brand residue.
ROOTS=(apps/nobe_backend/src apps/nobe_frontend/src crates)
PATTERN='HOOK_[A-Z0-9_]+|hook_(backend|frontend|tracing)|hook-(backend|frontend|tracing)|/opt/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/www/wwwroot/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/etc/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|ghcr\.io'

if rg --line-number --no-heading --hidden --ignore-case \
  --glob '!**/.git/**' \
  --glob '*.{rs,ts,tsx,js,jsx,mjs,cjs,json,toml,yml,yaml,md,sql,css,scss,html,sh,txt,xml,svg,po}' \
  "$PATTERN" "${ROOTS[@]}"; then
  echo "Legacy Hook branding remains in source; see matches above." >&2
  exit 1
else
  status=$?
  if [[ "$status" -ne 1 ]]; then
    echo "Source audit failed with ripgrep exit code $status." >&2
    exit "$status"
  fi
fi

echo "Source brand audit passed: no legacy Hook identifiers, environment variables, deployment paths, or GHCR references."
