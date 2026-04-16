#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

if ! sudo systemctl is-active --quiet "$MONGO_SERVICE"; then
  echo "[$TS] PANIC: MongoDB down, restarting" >> "$OPS_LOG_DIR/error.log"
  sudo systemctl restart "$MONGO_SERVICE"
fi
