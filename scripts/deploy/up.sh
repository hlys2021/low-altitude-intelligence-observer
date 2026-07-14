#!/usr/bin/env sh
set -eu

ENV_FILE="${1:-.env}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$REPO_ROOT"

"$SCRIPT_DIR/preflight.sh" "$ENV_FILE"
CLUEARK_ENV_FILE="$(cd "$(dirname "$ENV_FILE")" && pwd)/$(basename "$ENV_FILE")"
RELEASE_VERSION="${RELEASE_VERSION:-$(git rev-parse --short=12 HEAD)}"
export CLUEARK_ENV_FILE RELEASE_VERSION

docker compose --env-file "$ENV_FILE" build backend crawler web admin-web
docker compose --env-file "$ENV_FILE" up -d --no-build --force-recreate --wait --wait-timeout 600
docker compose --env-file "$ENV_FILE" ps
