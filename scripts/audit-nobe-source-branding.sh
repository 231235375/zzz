#!/usr/bin/env bash
set -euo pipefail

# Scan first-party application and crate source for legacy Hook branding.
# Generic programming terms such as React "hooks" and hook-form are intentional
# and are not considered product-brand residue.
ROOTS=(apps/nobe_backend/src apps/nobe_frontend/src crates)
PATTERN='HOOK_[A-Z0-9_]+|hook_(backend|frontend|tracing)|hook_api_[a-z0-9_]+|hook-(backend|frontend|tracing)|/opt/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/www/wwwroot/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/etc/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|ghcr\.io'

if grep -RInE --binary-files=without-match \
  --include='*.rs' --include='*.ts' --include='*.tsx' --include='*.js' \
  --include='*.jsx' --include='*.mjs' --include='*.cjs' --include='*.json' \
  --include='*.toml' --include='*.yml' --include='*.yaml' --include='*.md' \
  --include='*.sql' --include='*.css' --include='*.scss' --include='*.html' \
  --include='*.sh' --include='*.txt' --include='*.xml' --include='*.svg' \
  --include='*.po' -E "$PATTERN" "${ROOTS[@]}"; then
  echo "Legacy Hook branding remains in source; see matches above." >&2
  exit 1
else
  status=$?
  if [[ "$status" -ne 1 ]]; then
    echo "Source audit failed with grep exit code $status." >&2
    exit "$status"
  fi
fi

echo "Source brand audit passed: no legacy Hook identifiers, environment variables, deployment paths, or GHCR references."
