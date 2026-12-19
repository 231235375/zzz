#!/usr/bin/env bash
set -euo pipefail

# Audit every Git-tracked text file, not only application source directories.
# git grep -I skips binary files while still scanning extensionless files,
# dotfiles, workflow/config files, docs, scripts, lockfiles, and task notes.
# Match product-specific legacy identifiers and the old standalone brand name.
# Deliberately do not match generic technical terms such as React hooks,
# Git hooks, webhooks, hook-form, or framework lifecycle hooks.
CONTENT_PATTERN='HOOK_[A-Z0-9_]+|hook_(backend|frontend|tracing)|hook_api_[a-z0-9_]+|hook-(backend|frontend|tracing)|(^|[^[:alnum:]_])Hook([^[:alnum:]_]|$)|/opt/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/www/wwwroot/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|/etc/hook(-[[:alnum:]_-]+)?([^[:alnum:]_-]|$)|ghcr\\.io'

echo "Auditing all Git-tracked text files for legacy Nobe branding..."
set +e
git grep --no-index -nI -E "$CONTENT_PATTERN" -- 2>/dev/null
content_status=$?
set -e
# --no-index is not appropriate for a tracked-file audit; use git grep against
# the index so ignored/untracked build output is excluded and every tracked file
# is included.
set +e
git grep -nI -E "$CONTENT_PATTERN" --
content_status=$?
set -e
if [[ "$content_status" -eq 0 ]]; then
  echo "Legacy product-brand references remain in tracked text files." >&2
  exit 1
elif [[ "$content_status" -ne 1 ]]; then
  echo "Tracked text audit failed with git grep exit code $content_status." >&2
  exit "$content_status"
fi

echo "Auditing tracked paths for legacy Hook-branded filenames..."
set +e
git ls-files | grep -Ein '(^|/)(hook([_-][^/]+)?)(/|$)|(^|/)hook_(backend|frontend|tracing)(/|$)'
path_status=$?
set -e
if [[ "$path_status" -eq 0 ]]; then
  echo "Legacy Hook-branded tracked paths remain; see matches above." >&2
  exit 1
elif [[ "$path_status" -ne 1 ]]; then
  echo "Tracked path audit failed with grep exit code $path_status." >&2
  exit "$path_status"
fi

echo "Full-repository brand audit passed: no legacy Hook product identifiers, standalone brand references, deployment paths, GHCR references, or legacy branded paths."
