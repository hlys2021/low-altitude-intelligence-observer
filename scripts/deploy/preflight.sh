#!/usr/bin/env sh
set -eu

ENV_FILE="${1:-.env}"

if [ ! -f "$ENV_FILE" ]; then
  echo "Environment file not found: $ENV_FILE" >&2
  exit 1
fi

env_value() {
  key="$1"
  sed -n "s/^${key}=//p" "$ENV_FILE" | tail -n 1
}

errors=""
add_error() {
  errors="${errors}${errors:+, }$1"
}

required_keys="MONGO_INITDB_ROOT_USERNAME MONGO_INITDB_ROOT_PASSWORD MONGODB_USERNAME MONGODB_PASSWORD JWT_SECRET ADMIN_EMAIL ADMIN_PASSWORD CRAWLER_INGEST_SECRET CRAWLER_SECRET DEEPSEEK_API_KEY FEED_EMBEDDING_API_KEY REDIS_URL QDRANT_URL"
for key in $required_keys; do
  value="$(env_value "$key")"
  if [ -z "$value" ]; then
    add_error "${key}:missing"
  elif printf '%s' "$value" | grep -Eiq '(change[_-]?me|replace[_-]?with|your[_-]|placeholder)'; then
    add_error "${key}:placeholder"
  fi
done

check_length() {
  key="$1"
  minimum="$2"
  value="$(env_value "$key")"
  if [ -n "$value" ] && [ "${#value}" -lt "$minimum" ]; then
    add_error "${key}:min_length_${minimum}"
  fi
}

check_length MONGO_INITDB_ROOT_PASSWORD 20
check_length MONGODB_PASSWORD 20
check_length JWT_SECRET 32
check_length ADMIN_PASSWORD 16
check_length CRAWLER_INGEST_SECRET 24
check_length CRAWLER_SECRET 24
check_length DEEPSEEK_API_KEY 8
check_length FEED_EMBEDDING_API_KEY 8

[ "$(env_value MONGODB_USERNAME)" != "$(env_value MONGO_INITDB_ROOT_USERNAME)" ] || add_error "MONGODB_USERNAME:must_not_be_root"
[ "$(env_value MONGODB_PASSWORD)" != "$(env_value MONGO_INITDB_ROOT_PASSWORD)" ] || add_error "MONGODB_PASSWORD:must_differ_from_root"
[ "$(env_value CRAWLER_SECRET)" != "$(env_value CRAWLER_INGEST_SECRET)" ] || add_error "CRAWLER_SECRET:must_differ_from_ingest"

if [ -n "$errors" ]; then
  echo "Preflight rejected insecure configuration: $errors" >&2
  exit 1
fi

CLUEARK_ENV_FILE="$(cd "$(dirname "$ENV_FILE")" && pwd)/$(basename "$ENV_FILE")"
export CLUEARK_ENV_FILE
docker compose --env-file "$ENV_FILE" config --quiet
echo "Preflight passed for $CLUEARK_ENV_FILE (secret values were not printed)."
