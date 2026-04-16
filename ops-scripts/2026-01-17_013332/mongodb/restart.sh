#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

echo "[$TS] Restarting MongoDB" >> "$OPS_LOG_DIR/ops.log"
sudo systemctl restart "$MONGO_SERVICE"
sudo systemctl status "$MONGO_SERVICE" --no-pager >> "$OPS_LOG_DIR/ops.log"
