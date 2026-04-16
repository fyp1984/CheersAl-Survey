#!/usr/bin/env bash
set -e

echo "===== PM2 LIST ====="
pm2 list

echo
echo "===== ENV CHECK (via PM2 ID) ====="

for NAME in minisurvey-server xiaoju-survey-server; do
  echo
  echo "[$NAME]"

  # pm2 id 输出形如: [ 3 ]
  RAW_ID=$(pm2 id "$NAME" 2>/dev/null | head -n 1)

  # 提取纯数字
  PM2_ID=$(echo "$RAW_ID" | sed -E 's/[^0-9]//g')

  if [ -z "$PM2_ID" ]; then
    echo "  -> not running"
    continue
  fi

  echo "  PM2_ID=$PM2_ID"

  pm2 env "$PM2_ID" | grep -E \
    'NODE_ENV=|PORT=|DOTENV_CONFIG_PATH=|XIAOJU_SURVEY_MONGO_DB_NAME=|XIAOJU_SURVEY_MONGO_URL=' \
    || echo "  (no matched env output)"
done
