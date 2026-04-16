#!/usr/bin/env bash
set -e

# 服务器信息（如需修改，改 IP 或用户名）
SERVER_USER="FYP"
SERVER_IP="62.234.210.100"
REMOTE_DIR="/home/FYP/ops"

# 本地目标目录
LOCAL_BASE="/Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/ops-scripts"
TS=$(date +%F_%H%M%S)
LOCAL_DIR="${LOCAL_BASE}/${TS}"

# 创建本地目录
mkdir -p "${LOCAL_DIR}"

echo "[INFO] Downloading ${SERVER_USER}@${SERVER_IP}:${REMOTE_DIR} -> ${LOCAL_DIR}"

# 递归复制，保留权限与时间
scp -r -p ${SERVER_USER}@${SERVER_IP}:${REMOTE_DIR}/* "${LOCAL_DIR}/"

echo "[INFO] Done. Files saved in: ${LOCAL_DIR}"
echo "[INFO] Latest snapshot symlink update"

# 维护一个 latest 软链接方便快速查看
ln -sfn "${LOCAL_DIR}" "${LOCAL_BASE}/latest"

