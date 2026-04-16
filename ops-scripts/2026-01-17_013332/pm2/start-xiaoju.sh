#!/usr/bin/env bash
set -e

APP_NAME="xiaoju-survey-server"
APP_DIR="/home/FYP/xiaoju-survey/server"
ENTRY="dist/main.js"

echo "[start-xiaoju] ensure pm2 daemon"
pm2 ping >/dev/null 2>&1 || pm2 resurrect || true

echo "[start-xiaoju] delete old process to clear env"
pm2 delete "$APP_NAME" >/dev/null 2>&1 || true

echo "[start-xiaoju] start $APP_NAME with explicit env"

NODE_ENV=production \
PORT=3000 \
DOTENV_CONFIG_PATH="$APP_DIR/.env.production" \
XIAOJU_SURVEY_MONGO_DB_NAME="survey" \
XIAOJU_SURVEY_MONGO_URL="mongodb://admin:StrongPassword123!@127.0.0.1:27017/survey?authSource=admin&retryWrites=true&w=majority&maxPoolSize=50&minPoolSize=5&connectTimeoutMS=30000&socketTimeoutMS=30000&serverSelectionTimeoutMS=30000" \
pm2 start "$APP_DIR/$ENTRY" \
  --name "$APP_NAME" \
  --cwd "$APP_DIR" \
  --time

pm2 save

echo "[start-xiaoju] verify env via pid"
PID=$(pm2 pid "$APP_NAME")
pm2 env "$PID" | grep -E "NODE_ENV|PORT|DOTENV_CONFIG_PATH|XIAOJU_SURVEY_MONGO_DB_NAME|XIAOJU_SURVEY_MONGO_URL"
