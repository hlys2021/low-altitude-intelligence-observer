#!/usr/bin/env sh
set -eu

ENV_FILE="${1:-.env}"
BACKUP_DIR="${2:-backups}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"
"$REPO_ROOT/scripts/deploy/preflight.sh" "$ENV_FILE"

case "$BACKUP_DIR" in
  /*) RESOLVED_BACKUP_DIR="$BACKUP_DIR" ;;
  *) RESOLVED_BACKUP_DIR="$REPO_ROOT/$BACKUP_DIR" ;;
esac
case "$RESOLVED_BACKUP_DIR" in
  "$REPO_ROOT"/*) ;;
  *) echo "Backup directory must stay inside the repository workspace" >&2; exit 1 ;;
esac

mkdir -p "$RESOLVED_BACKUP_DIR"
chmod 700 "$RESOLVED_BACKUP_DIR"
STAMP="$(date -u +%Y%m%d-%H%M%S)"
ARCHIVE_NAME="mongodb-${STAMP}.archive.gz"
CONTAINER_ARCHIVE="/tmp/$ARCHIVE_NAME"
HOST_ARCHIVE="$RESOLVED_BACKUP_DIR/$ARCHIVE_NAME"

cleanup() {
  docker compose --env-file "$ENV_FILE" exec -T mongodb rm -f "$CONTAINER_ARCHIVE" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker compose --env-file "$ENV_FILE" exec -T mongodb sh -c \
  'mongodump --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive="$1" --gzip' \
  -- "$CONTAINER_ARCHIVE"
docker cp "clueark-mongodb:$CONTAINER_ARCHIVE" "$HOST_ARCHIVE"
test -s "$HOST_ARCHIVE"

tar -czf "$RESOLVED_BACKUP_DIR/config-${STAMP}.tar.gz" \
  docker-compose.yml .env.example deploy docs/runbook
(
  cd "$RESOLVED_BACKUP_DIR"
  sha256sum "$ARCHIVE_NAME" "config-${STAMP}.tar.gz" >"SHA256SUMS-${STAMP}.txt"
)

echo "Backup completed in $RESOLVED_BACKUP_DIR (runtime .env was not archived)."
