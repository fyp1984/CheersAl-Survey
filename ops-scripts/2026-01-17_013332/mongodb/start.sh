#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

echo "[$TS] Starting MongoDB" >> "$OPS_LOG_DIR/ops.log"
sudo systemctl start "$MONGO_SERVICE"
sudo systemctl status "$MONGO_SERVICE" --no-pager >> "$OPS_LOG_DIR/ops.log"
