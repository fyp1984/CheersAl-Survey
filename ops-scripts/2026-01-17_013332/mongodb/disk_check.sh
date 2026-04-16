#!/usr/bin/env bash
source "$(dirname "$0")/env.sh"

df -h "$MONGO_DATA_DIR" >> "$OPS_LOG_DIR/metrics.log"
du -sh "$MONGO_DATA_DIR" >> "$OPS_LOG_DIR/metrics.log"
