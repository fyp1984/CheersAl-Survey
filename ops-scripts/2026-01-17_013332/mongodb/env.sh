#!/usr/bin/env bash

# ===== 基础身份 =====
export OPS_USER="FYP"
export OPS_HOME="/home/FYP/ops/mongodb"
export OPS_LOG_DIR="${OPS_HOME}/logs"

# ===== MongoDB 服务 =====
export MONGO_SERVICE="mongod"
export MONGO_PORT=27017
export MONGO_HOST="127.0.0.1"

# MongoDB 客户端（系统安装路径）
export MONGOSH_BIN="/usr/bin/mongosh"
# MongoDB 客户端（自动发现）
export MONGOSH_BIN="$(command -v mongosh)"

if [ ! -x "$MONGOSH_BIN" ]; then
  echo "[ERROR] mongosh not found in PATH" >&2
  exit 1
fi


# MongoDB 路径
export MONGO_DATA_DIR="/data/mongodb"
export MONGO_LOG_FILE="/var/log/mongodb/mongod.log"

# 时间戳
export TS="$(date '+%Y-%m-%d %H:%M:%S')"

mkdir -p "$OPS_LOG_DIR"
