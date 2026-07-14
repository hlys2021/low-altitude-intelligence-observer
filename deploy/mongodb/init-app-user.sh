#!/bin/sh
set -eu

mongosh --quiet \
  --username "$MONGO_INITDB_ROOT_USERNAME" \
  --password "$MONGO_INITDB_ROOT_PASSWORD" \
  --authenticationDatabase admin \
  --eval '
    const adminDb = db.getSiblingDB("admin");
    const username = process.env.MONGODB_USERNAME;
    const password = process.env.MONGODB_PASSWORD;
    const database = process.env.MONGODB_DATABASE;
    if (!adminDb.getUser(username)) {
      adminDb.createUser({
        user: username,
        pwd: password,
        roles: [{ role: "readWrite", db: database }]
      });
    }
  '
