#!/usr/bin/env bash
set -e

APP_NAME="minisurvey-server"
PORT=3001

echo "[stop-mini] pm2 stop $APP_NAME"
pm2 stop "$APP_NAME" || true
pm2 delete "$APP_NAME" || true

echo "[stop-mini] ensure port $PORT released"
sudo fuser -k ${PORT}/tcp || true

pm2 save
pm2 status
