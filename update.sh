#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$ROOT_DIR/.env"
COMPOSE_ARGS=()
COMPOSE_FILES="${NOBE_COMPOSE_FILES:-${HOOK_COMPOSE_FILES:-}}"

set_compose_args() {
  COMPOSE_ARGS=(--env-file "$ENV_FILE")
  if [[ -z "${COMPOSE_FILES:-}" ]]; then
    COMPOSE_ARGS+=(-f docker-compose.yml)
  else
    local old_ifs="$IFS"
    local file
    IFS=':'
    local files=($COMPOSE_FILES)
    IFS="$old_ifs"

    for file in "${files[@]}"; do
      COMPOSE_ARGS+=(-f "$file")
    done
  fi
}

require_env_file() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo ".env is missing. Run ./scripts/create-docker-env.sh first." >&2
    exit 1
  fi
}

update_source() {
  if [[ ! -d "$ROOT_DIR/.git" ]]; then
    return
  fi

  git -C "$ROOT_DIR" pull --ff-only
}

update_dependency_images() {
  set_compose_args
  docker compose "${COMPOSE_ARGS[@]}" pull --ignore-buildable
}

rebuild_hook() {
  set_compose_args
  docker compose "${COMPOSE_ARGS[@]}" up -d --build
}

require_env_file
cd "$ROOT_DIR"
update_source
update_dependency_images
rebuild_hook

echo "Nobe is updated successfully. Docker named volumes were not removed."
