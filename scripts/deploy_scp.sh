#!/bin/bash

# scripts/deploy_scp.sh
# 版本: 2.0
# 修改日期: 2026-01-10
# 功能: 
#   1. 解析 .env.prod 配置
#   2. 过滤不必要文件并同步应用代码 (rsync/scp)
#   3. 显式推送 Nginx 配置文件并校验完整性 (MD5)
#   4. 触发远程服务器更新脚本 (update_nginx_config.sh)
# 用法: ./deploy_scp.sh

# 基础配置
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$PROJECT_ROOT/.env"
LOG_FILE="$PROJECT_ROOT/logs/deploy_scp_$(date +%Y%m%d).log"
TEMP_DIR="/tmp/minisurvey_deploy_$(date +%s)"

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# 帮助信息
usage() {
    echo "Usage: $0"
    echo "This script deploys the MiniSurvey application to the production server defined in .env"
}

# 日志函数
log() {
    local level=$1
    local msg=$2
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    local color=$NC
    
    case $level in
        "INFO") color=$GREEN ;;
        "WARN") color=$YELLOW ;;
        "ERROR") color=$RED ;;
    esac
    
    echo -e "${color}${timestamp} [${level}] ${msg}${NC}" | tee -a "$LOG_FILE"
}

# 获取本地文件 MD5 (兼容 macOS/Linux)
get_local_md5() {
    local file=$1
    if [[ "$OSTYPE" == "darwin"* ]]; then
        md5 -q "$file"
    else
        md5sum "$file" | awk '{print $1}'
    fi
}

# 获取远程文件 MD5
get_remote_md5() {
    local file=$1
    ssh -o StrictHostKeyChecking=no -p "$SSH_PORT" "$SERVER_USER@$SERVER_IP" "md5sum $file" 2>/dev/null | awk '{print $1}'
}

# 1. 检查并加载配置文件
log "INFO" "Checking configuration file: $ENV_FILE"
if [ ! -f "$ENV_FILE" ]; then
    log "ERROR" "Config file not found: $ENV_FILE"
    exit 1
fi

SERVER_IP=$(grep -E "^\s*SERVER_IP\s*=" "$ENV_FILE" | tail -n1 | cut -d '=' -f2- | tr -d '"' | tr -d "'")
SERVER_USER=$(grep -E "^\s*SERVER_USER\s*=" "$ENV_FILE" | tail -n1 | cut -d '=' -f2- | tr -d '"' | tr -d "'")
SSH_PORT=$(grep -E "^\s*SSH_PORT\s*=" "$ENV_FILE" | tail -n1 | cut -d '=' -f2- | tr -d '"' | tr -d "'")
DEPLOY_PATH=$(grep -E "^\s*APP_ROOT_DIR\s*=" "$ENV_FILE" | tail -n1 | cut -d '=' -f2- | tr -d '"' | tr -d "'")
SERVER_USER=${SERVER_USER:-FYP}
SSH_PORT=${SSH_PORT:-22}

# 检查必要变量
if [ -z "$SERVER_IP" ] || [ -z "$DEPLOY_PATH" ]; then
    log "ERROR" "Missing required config in $ENV_FILE (SERVER_IP or APP_ROOT_DIR)"
    exit 1
fi

log "INFO" "Target Server: $SERVER_USER@$SERVER_IP (SSH_PORT=$SSH_PORT)"
log "INFO" "Deploy Path: $DEPLOY_PATH"

# 2. 准备文件清单与过滤
log "INFO" "Preparing file list..."
mkdir -p "$TEMP_DIR"
mkdir -p "$(dirname "$LOG_FILE")"

# 定义排除规则
EXCLUDE_FILE="$TEMP_DIR/exclude.txt"
cat > "$EXCLUDE_FILE" <<EOF
.git/
.gitignore
.DS_Store
.idea/
.vscode/
.env.dev
.env.test
config.dev.json
*.tmp
*.bak
*.swp
*.log
node_modules/
dist/
coverage/
logs/
__test__/
test/
EOF

# 显示概览
if command -v rsync &> /dev/null; then
    rsync -avn --exclude-from="$EXCLUDE_FILE" "$PROJECT_ROOT/" "$TEMP_DIR/" > "$TEMP_DIR/file_list.txt"
else
    find "$PROJECT_ROOT" -type f -not -path "*/.*" > "$TEMP_DIR/file_list.txt"
fi

echo -e "${YELLOW}Files to be deployed (First 20):${NC}"
head -n 20 "$TEMP_DIR/file_list.txt"
echo -e "${YELLOW}... and more ($(wc -l < "$TEMP_DIR/file_list.txt" | tr -d ' ') files total)${NC}"

# 3. 用户确认
read -p "Are you sure you want to deploy these files to production? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log "WARN" "Deployment cancelled by user."
    rm -rf "$TEMP_DIR"
    exit 0
fi

START_TIME=$(date +%s)

# 4. 执行应用代码传输 (Rsync)
log "INFO" "Starting application code transfer..."
if command -v rsync &> /dev/null; then
    rsync -avz -e "ssh -o StrictHostKeyChecking=no -p $SSH_PORT" \
        --exclude-from="$EXCLUDE_FILE" \
        "$PROJECT_ROOT/" "$SERVER_USER@$SERVER_IP:$DEPLOY_PATH/"
    RET=$?
else
    # 降级方案
    log "INFO" "Rsync not found, using SCP..."
    rsync -av --exclude-from="$EXCLUDE_FILE" "$PROJECT_ROOT/" "$TEMP_DIR/stage/"
    scp -r -o StrictHostKeyChecking=no -P "$SSH_PORT" "$TEMP_DIR/stage/"* "$SERVER_USER@$SERVER_IP:$DEPLOY_PATH/"
    RET=$?
fi

if [ $RET -eq 0 ]; then
    STATUS="Success"
else
    STATUS="Failed"
    log "ERROR" "Code transfer failed."
fi

# 5. 推送 Nginx 配置文件 (SCP + Retry + MD5校验)
if [ "$STATUS" == "Success" ]; then
    log "INFO" "Pushing Nginx configuration files explicitly..."
    
    NGINX_CONF_LOCAL="$PROJECT_ROOT/nginx/nginx.conf"
    SITE_CONF_LOCAL="$PROJECT_ROOT/nginx/minisurvey.conf"
    REMOTE_NGINX_DIR="$DEPLOY_PATH/nginx"
    
    # 文件存在性检查
    if [ ! -f "$NGINX_CONF_LOCAL" ] || [ ! -f "$SITE_CONF_LOCAL" ]; then
        log "ERROR" "Local Nginx config files missing."
        STATUS="Failed"
    else
        # 传输循环 (Retry Mechanism)
        for file in "$NGINX_CONF_LOCAL" "$SITE_CONF_LOCAL"; do
            FILENAME=$(basename "$file")
            REMOTE_FILE="$REMOTE_NGINX_DIR/$FILENAME"
            
            log "INFO" "Transferring $FILENAME..."
            
            MAX_RETRIES=3
            COUNT=0
            SUCCESS=false
            
            while [ $COUNT -lt $MAX_RETRIES ]; do
                scp -p -P "$SSH_PORT" "$file" "$SERVER_USER@$SERVER_IP:$REMOTE_FILE"
                if [ $? -eq 0 ]; then
                    # MD5 校验
                    LOCAL_MD5=$(get_local_md5 "$file")
                    REMOTE_MD5=$(get_remote_md5 "$REMOTE_FILE")
                    
                    if [ "$LOCAL_MD5" == "$REMOTE_MD5" ]; then
                        log "INFO" "Checksum verified for $FILENAME ($LOCAL_MD5)"
                        SUCCESS=true
                        break
                    else
                        log "WARN" "Checksum mismatch for $FILENAME. Retrying..."
                    fi
                else
                    log "WARN" "SCP failed for $FILENAME. Retrying..."
                fi
                COUNT=$((COUNT+1))
                sleep 2
            done
            
            if [ "$SUCCESS" = false ]; then
                log "ERROR" "Failed to transfer and verify $FILENAME after $MAX_RETRIES attempts."
                STATUS="Failed"
                break
            fi
        done
    fi
fi

# 6. 服务器端 Nginx 配置更新与重载 (触发远程脚本)
if [ "$STATUS" == "Success" ]; then
    log "INFO" "Executing remote Nginx update operations..."
    
    # 确保远程脚本有执行权限
    ssh -o StrictHostKeyChecking=no -p "$SSH_PORT" "$SERVER_USER@$SERVER_IP" "chmod +x $DEPLOY_PATH/scripts/update_nginx_config.sh"
    
    # 执行远程脚本 (使用 -tt 支持 sudo 交互)
    # 脚本已简化，不再需要参数，会自动推导路径
    ssh -tt -o StrictHostKeyChecking=no -p "$SSH_PORT" "$SERVER_USER@$SERVER_IP" "$DEPLOY_PATH/scripts/update_nginx_config.sh"
    
    if [ $? -eq 0 ]; then
        log "INFO" "Remote Nginx operations completed successfully."
    else
        log "ERROR" "Remote Nginx operations failed."
        STATUS="Failed"
    fi
fi

# 7. 触发远程服务重建与重启
if [ "$STATUS" == "Success" ]; then
    log "INFO" "Triggering remote service upgrade (Rebuild & Restart)..."
    
    # 确保远程脚本有执行权限
    ssh -o StrictHostKeyChecking=no -p "$SSH_PORT" "$SERVER_USER@$SERVER_IP" "chmod +x $DEPLOY_PATH/scripts/start_service.sh"
    
    # 执行远程升级命令
    ssh -tt -o StrictHostKeyChecking=no -p "$SSH_PORT" "$SERVER_USER@$SERVER_IP" "cd $DEPLOY_PATH && ./scripts/start_service.sh upgrade"
    
    if [ $? -eq 0 ]; then
        log "INFO" "Service upgrade triggered successfully."
    else
        log "ERROR" "Service upgrade failed."
        STATUS="Failed"
    fi
fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# 8. 结果汇总
echo -e "${BLUE}========================================${NC}"
if [ "$STATUS" == "Success" ]; then
    log "INFO" "Deployment Completed Successfully"
    echo -e "${GREEN}Time Elapsed: ${DURATION} seconds${NC}"
else
    log "ERROR" "Deployment Failed. Check logs for details."
fi
echo -e "${BLUE}========================================${NC}"

# 清理
rm -rf "$TEMP_DIR"
