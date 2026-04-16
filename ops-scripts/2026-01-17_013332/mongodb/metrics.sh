#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

{
  echo "[$TS] === MongoDB Metrics ==="
  $MONGOSH_BIN --quiet --eval 'db.serverStatus().mem'
  $MONGOSH_BIN --quiet --eval 'db.serverStatus().wiredTiger.cache'
  $MONGOSH_BIN --quiet --eval 'db.serverStatus().connections'
} >> "$OPS_LOG_DIR/metrics.log"
