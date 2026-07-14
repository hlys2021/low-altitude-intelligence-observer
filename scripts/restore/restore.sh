#!/usr/bin/env sh
set -eu

ARCHIVE="${1:?usage: restore.sh ARCHIVE [ENV_FILE] --confirm}"
ENV_FILE="${2:-.env}"
CONFIRM="${3:-}"
if [ "$CONFIRM" != "--confirm" ]; then
  echo "Restore uses --drop and requires --confirm" >&2
  exit 1
fi
if [ ! -f "$ARCHIVE" ]; then
  echo "Backup archive not found: $ARCHIVE" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
ARCHIVE="$(cd "$(dirname "$ARCHIVE")" && pwd)/$(basename "$ARCHIVE")"
cd "$REPO_ROOT"
"$REPO_ROOT/scripts/deploy/preflight.sh" "$ENV_FILE"

CONTAINER_ARCHIVE="/tmp/restore-$(basename "$ARCHIVE")"
cleanup() {
  docker compose --env-file "$ENV_FILE" exec -T mongodb rm -f "$CONTAINER_ARCHIVE" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker cp "$ARCHIVE" "clueark-mongodb:$CONTAINER_ARCHIVE"
docker compose --env-file "$ENV_FILE" exec -T mongodb sh -c \
  'mongorestore --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive="$1" --gzip --drop' \
  -- "$CONTAINER_ARCHIVE"

echo "Restore completed. Run application health and data assertions before release."
