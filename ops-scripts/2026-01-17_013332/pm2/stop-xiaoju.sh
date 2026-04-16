#!/usr/bin/env bash
set -e

APP_NAME="xiaoju-survey-server"

echo "[stop-xiaoju] stop $APP_NAME"
pm2 stop "$APP_NAME" || true
pm2 delete "$APP_NAME" || true
pm2 save

echo "[stop-xiaoju] done"
