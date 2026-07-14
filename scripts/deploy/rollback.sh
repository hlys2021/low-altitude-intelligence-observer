#!/usr/bin/env sh
set -eu

RELEASE_VERSION="${1:?usage: rollback.sh RELEASE_VERSION [ENV_FILE]}"
ENV_FILE="${2:-.env}"
case "$RELEASE_VERSION" in
  *[!A-Za-z0-9._-]*) echo "Invalid release version" >&2; exit 1 ;;
esac

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"
"$SCRIPT_DIR/preflight.sh" "$ENV_FILE"

PROJECT_NAME="${COMPOSE_PROJECT_NAME:-clueark}"
for component in backend crawler web admin-web; do
  docker image inspect "${PROJECT_NAME}-${component}:${RELEASE_VERSION}" >/dev/null
done

CLUEARK_ENV_FILE="$(cd "$(dirname "$ENV_FILE")" && pwd)/$(basename "$ENV_FILE")"
export CLUEARK_ENV_FILE RELEASE_VERSION
docker compose --env-file "$ENV_FILE" up -d --no-build --force-recreate --wait --wait-timeout 600
docker compose --env-file "$ENV_FILE" ps
