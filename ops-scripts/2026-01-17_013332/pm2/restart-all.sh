#!/usr/bin/env bash
set -e

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

echo "[restart-all] restart minisurvey"
"$SCRIPT_DIR/stop-mini.sh"
sleep 1
"$SCRIPT_DIR/start-mini.sh"

echo "[restart-all] restart xiaoju"
"$SCRIPT_DIR/stop-xiaoju.sh"
sleep 1
"$SCRIPT_DIR/start-xiaoju.sh"

echo "[restart-all] pm2 status"
pm2 list
