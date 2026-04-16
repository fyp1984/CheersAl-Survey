#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

if sudo systemctl is-active --quiet "$MONGO_SERVICE"; then
  echo "[$TS] MongoDB running" >> "$OPS_LOG_DIR/health.log"
else
  echo "[$TS] MongoDB NOT running" >> "$OPS_LOG_DIR/error.log"
fi
