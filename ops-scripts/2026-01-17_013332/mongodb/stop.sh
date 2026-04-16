#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

echo "[$TS] Stopping MongoDB" >> "$OPS_LOG_DIR/ops.log"
sudo systemctl stop "$MONGO_SERVICE"
