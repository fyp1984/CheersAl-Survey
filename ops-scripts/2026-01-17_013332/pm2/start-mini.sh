#!/usr/bin/env bash
set -e

APP_NAME="minisurvey-server"
APP_DIR="/home/FYP/xiaoju-survey/server"
ENTRY="dist/main.js"

echo "[start-mini] ensure pm2 daemon"
pm2 ping >/dev/null 2>&1 || pm2 resurrect || true

echo "[start-mini] delete old app to clear pm2 env"
pm2 delete "$APP_NAME" >/dev/null 2>&1 || true

echo "[start-mini] start with explicit env (override dump.pm2)"

NODE_ENV=minisurvey \
PORT=3001 \
DOTENV_CONFIG_PATH="$APP_DIR/.env.minisurvey" \
XIAOJU_SURVEY_MONGO_DB_NAME="minisurvey" \
XIAOJU_SURVEY_MONGO_URL="mongodb://admin:StrongPassword123!@127.0.0.1:27017/minisurvey?authSource=admin&retryWrites=true&w=majority&maxPoolSize=50&minPoolSize=5&connectTimeoutMS=30000&socketTimeoutMS=30000&serverSelectionTimeoutMS=30000" \
pm2 start "$APP_DIR/$ENTRY" \
  --name "$APP_NAME" \
  --cwd "$APP_DIR" \
  --time

pm2 save

echo "[start-mini] verify runtime env"
RAW_ID=$(pm2 id "$APP_NAME" | head -n 1)
PM2_ID=$(echo "$RAW_ID" | sed -E 's/[^0-9]//g')

pm2 env "$PM2_ID" | grep -E \
  'NODE_ENV=|PORT=|DOTENV_CONFIG_PATH=|XIAOJU_SURVEY_MONGO_DB_NAME=|XIAOJU_SURVEY_MONGO_URL='
