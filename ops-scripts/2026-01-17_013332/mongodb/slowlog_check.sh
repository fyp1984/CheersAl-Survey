#!/usr/bin/env bash
sudo setfacl -m u:FYP:r /var/log/mongodb/mongod.log

source "$(dirname "$0")/env.sh"

grep -i "slow" "$MONGO_LOG_FILE" | tail -n 20 >> "$OPS_LOG_DIR/metrics.log"
