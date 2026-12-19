#!/usr/bin/env bash
set -euo pipefail

OLD_PREFIX="${NOBE_OLD_REDIS_PREFIX:-hook}"
NEW_PREFIX="${NOBE_NEW_REDIS_PREFIX:-nobe}"
APPLY=0
REDIS_CLI="${REDIS_CLI:-redis-cli}"

usage() {
  cat <<'USAGE'
Safely migrate Redis keys from the old Nobe namespace to the new namespace.

Usage:
  scripts/migrate-redis-prefix.sh [--apply]

Environment:
  REDISCLI_AUTH             Redis password (recommended over command-line passwords)
  REDIS_CLI                 redis-cli executable (default: redis-cli)
  NOBE_OLD_REDIS_PREFIX     Source prefix (default: hook)
  NOBE_NEW_REDIS_PREFIX     Destination prefix (default: nobe)

Without --apply, the script performs a dry run. Stop all application writers
before applying. RENAME preserves the source key's TTL. Existing destination
keys are never overwritten. The script is resumable: rerun it after resolving
any reported collisions.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply) APPLY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [[ -z "$OLD_PREFIX" || -z "$NEW_PREFIX" || "$OLD_PREFIX" == "$NEW_PREFIX" ]]; then
  echo "Old and new Redis prefixes must be non-empty and different" >&2
  exit 2
fi

command -v "$REDIS_CLI" >/dev/null 2>&1 || {
  echo "redis-cli is required" >&2
  exit 127
}

# Verify connectivity before scanning so an authentication/network error cannot
# be mistaken for an empty keyspace.
"$REDIS_CLI" --raw PING >/dev/null

scanned=0
moved=0
collisions=0
failed=0
key_file="$(mktemp)"
trap 'rm -f "$key_file"' EXIT
"$REDIS_CLI" --raw --scan --pattern "$OLD_PREFIX:*" > "$key_file"

while IFS= read -r source_key; do
  [[ -n "$source_key" ]] || continue
  scanned=$((scanned + 1))
  suffix="${source_key#"$OLD_PREFIX":}"
  destination_key="$NEW_PREFIX:$suffix"

  if [[ "$APPLY" -eq 0 ]]; then
    printf 'DRY-RUN %s -> %s\n' "$source_key" "$destination_key"
    continue
  fi

  if "$REDIS_CLI" --raw EXISTS "$destination_key" | grep -qx '1'; then
    printf 'COLLISION %s (destination already exists: %s)\n' "$source_key" "$destination_key" >&2
    collisions=$((collisions + 1))
    continue
  fi

  if "$REDIS_CLI" --raw RENAME "$source_key" "$destination_key" >/dev/null; then
    moved=$((moved + 1))
  else
    printf 'FAILED %s -> %s\n' "$source_key" "$destination_key" >&2
    failed=$((failed + 1))
  fi
done < "$key_file"

printf 'Scanned: %d; moved: %d; collisions: %d; failed: %d\n' "$scanned" "$moved" "$collisions" "$failed"

if [[ "$collisions" -gt 0 || "$failed" -gt 0 ]]; then
  exit 1
fi
