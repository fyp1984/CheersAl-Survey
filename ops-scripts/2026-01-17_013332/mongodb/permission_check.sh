#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

OWNER=$(stat -c '%U' "$MONGO_DATA_DIR")

if [ "$OWNER" != "mongod" ]; then
  echo "[$TS] ERROR: Data dir owner=$OWNER expected=mongod" \
    >> "$OPS_LOG_DIR/error.log"
fi
