#!/usr/bin/env sh
set -eu

ACTION="${1:?usage: mongo-persistence-probe.sh write|expect VALUE}"
EXPECTED="${2:-}"

mongo_eval() {
  mongosh --quiet \
    --username "$MONGO_INITDB_ROOT_USERNAME" \
    --password "$MONGO_INITDB_ROOT_PASSWORD" \
    --authenticationDatabase admin \
    --eval "$1"
}

case "$ACTION" in
  write)
    mongo_eval '
      const appDb = db.getSiblingDB(process.env.MONGODB_DATABASE);
      appDb.s1_persistence_probes.updateOne(
        { _id: "s1-gate" },
        { $set: { value: "before-backup", updatedAt: new Date() } },
        { upsert: true }
      );
      print("probe-written");
    '
    ;;
  mutate)
    mongo_eval '
      const appDb = db.getSiblingDB(process.env.MONGODB_DATABASE);
      appDb.s1_persistence_probes.updateOne(
        { _id: "s1-gate" },
        { $set: { value: "after-backup", updatedAt: new Date() } }
      );
      print("probe-mutated");
    '
    ;;
  expect)
    if [ -z "$EXPECTED" ]; then
      echo "expected value is required" >&2
      exit 1
    fi
    actual="$(mongo_eval '
      const appDb = db.getSiblingDB(process.env.MONGODB_DATABASE);
      const row = appDb.s1_persistence_probes.findOne({ _id: "s1-gate" });
      print(row ? row.value : "<missing>");
    ' | tail -n 1)"
    if [ "$actual" != "$EXPECTED" ]; then
      echo "probe mismatch: expected=$EXPECTED actual=$actual" >&2
      exit 1
    fi
    echo "probe-ok:$actual"
    ;;
  *)
    echo "unknown action: $ACTION" >&2
    exit 1
    ;;
esac
