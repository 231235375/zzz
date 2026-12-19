#!/usr/bin/env bash
set -euo pipefail

# Classify all tracked text matches. Active project files must be free of legacy
# branding. Historical .codex-tasks records are scanned and reported separately:
# they document past work and are intentionally preserved as historical context.
# The audit script itself contains the search expressions by design.
CONTENT_PATTERN='HOOK_[A-Z0-9_]+|hook_(backend|frontend|tracing)|hook_api_[a-z0-9_]+|hook-(backend|frontend|tracing)|(^|[^[:alnum:]_])Hook([^[:alnum:]_]|$)|/opt/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/www/wwwroot/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/etc/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|ghcr\\.io'

echo "Auditing all Git-tracked text files for active legacy Nobe branding..."
set +e
git grep -nI -E "$CONTENT_PATTERN" -- . ':(exclude).codex-tasks/**' ':(exclude)scripts/audit-nobe-source-branding.sh'
active_status=$?
set -e
if [[ "$active_status" -eq 0 ]]; then
  echo "Active legacy product-brand references remain in tracked text files." >&2
  exit 1
elif [[ "$active_status" -ne 1 ]]; then
  echo "Tracked text audit failed with git grep exit code $active_status." >&2
  exit "$active_status"
fi

echo "Scanning preserved historical task records for classification..."
set +e
historical_matches=$(git grep -nI -E "$CONTENT_PATTERN" -- .codex-tasks/ || true)
set -e
if [[ -n "$historical_matches" ]]; then
  historical_files=$(printf '%s\\n' "$historical_matches" | cut -d: -f1 | sort -u | wc -l | tr -d ' ')
  historical_lines=$(printf '%s\\n' "$historical_matches" | wc -l | tr -d ' ')
  echo "Historical archive only: $historical_lines legacy-name mentions across $historical_files tracked task files; retained as historical records."
else
  echo "No legacy-name mentions in historical task records."
fi

echo "Auditing active tracked paths for legacy Hook-branded filenames..."
set +e
git ls-files | grep -v '^.codex-tasks/' | grep -Ein '(^|/)(hook|hook_backend|hook_frontend|hook_tracing|hook-backend|hook-frontend|hook-tracing)(/|$)'
path_status=$?
set -e
if [[ "$path_status" -eq 0 ]]; then
  echo "Legacy Hook-branded active paths remain; see matches above." >&2
  exit 1
elif [[ "$path_status" -ne 1 ]]; then
  echo "Tracked path audit failed with grep exit code $path_status." >&2
  exit "$path_status"
fi

echo "Full active-repository brand audit passed; historical task records were scanned and classified separately."
