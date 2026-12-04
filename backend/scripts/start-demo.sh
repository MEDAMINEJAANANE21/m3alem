#!/bin/bash
# Entry point of backend/Dockerfile.demo: starts MongoDB, seeds the demo data, then the API.
set -euo pipefail

DB_PATH=/tmp/mongo
mkdir -p "$DB_PATH"

# 0.25 GB is the smallest WiredTiger cache: the free plan only has 512 MB of memory.
mongod --dbpath "$DB_PATH" --bind_ip 127.0.0.1 --port 27017 \
    --wiredTigerCacheSizeGB 0.25 --logpath /tmp/mongod.log &
mongo_pid=$!

until (echo > /dev/tcp/127.0.0.1/27017) 2>/dev/null; do
    if ! kill -0 "$mongo_pid" 2>/dev/null; then
        echo "MongoDB failed to start:" >&2
        tail -n 50 /tmp/mongod.log >&2
        exit 1
    fi
    sleep 1
done

export MONGODB_URI=mongodb://127.0.0.1:27017/m3alem

# The seed script refuses NODE_ENV=production on purpose; this database is a throwaway demo one.
NODE_ENV=development node backend/scripts/seed.js

node backend/src/server.js &

# Stop the container as soon as one process stops: Render restarts it.
wait -n
exit 1
