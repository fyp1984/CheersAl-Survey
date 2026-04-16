#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

if ! ss -lnt | grep -q ":${MONGO_PORT}"; then
  echo "[$TS] ERROR: MongoDB port not listening" >> "$OPS_LOG_DIR/error.log"
  exit 1
fi

$MONGOSH_BIN --quiet --eval 'db.serverStatus().connections' \
  >> "$OPS_LOG_DIR/health.log" 2>>"$OPS_LOG_DIR/error.log"
