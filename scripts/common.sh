#!/bin/bash

# common.sh - 公共函数与配置加载
# 存放路径: /home/FYP/MiniSurvey/scripts/common.sh

# 基础配置
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$PROJECT_ROOT/.env"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 1. 加载环境变量 (优先加载，以便后续逻辑可以使用或覆盖)
if [ -f "$ENV_FILE" ]; then
    # 自动导出变量，忽略注释行
    set -a
    source "$ENV_FILE"
    set +a
else
    # 此时无法记录日志到文件，只能输出到屏幕
    echo -e "${RED}[ERROR] .env file not found at $ENV_FILE${NC}"
    exit 1
fi

# 2. 确定日志目录 (LOG_DIR)
# 逻辑：
# - 如果 .env 中定义了 LOG_DIR 且该目录在本地确实存在 (适用于 Linux 生产环境) -> 使用它
# - 否则 (适用于 macOS 开发环境或路径无效) -> 强制使用项目根目录下的 logs
if [ -n "$LOG_DIR" ] && [ -d "$LOG_DIR" ]; then
    # 保持 .env 中的配置
    :
else
    # 覆盖为本地路径
    LOG_DIR="$PROJECT_ROOT/logs"
fi

DATE_STR=$(date "+%Y%m%d_%H%M%S")

# 确保日志目录存在
mkdir -p "$LOG_DIR"

# 日志函数
log_info() {
    local msg="[INFO] $(date '+%Y-%m-%d %H:%M:%S') - $1"
    echo -e "${GREEN}${msg}${NC}"
    echo "$msg" >> "$LOG_DIR/operation.log"
}

log_warn() {
    local msg="[WARN] $(date '+%Y-%m-%d %H:%M:%S') - $1"
    echo -e "${YELLOW}${msg}${NC}"
    echo "$msg" >> "$LOG_DIR/operation.log"
}

log_error() {
    local msg="[ERROR] $(date '+%Y-%m-%d %H:%M:%S') - $1"
    echo -e "${RED}${msg}${NC}"
    echo "$msg" >> "$LOG_DIR/operation.log" >&2
}

# Dry-run 检查
# 使用: dry_run_check "command to execute"
dry_run_check() {
    if [ "${DRY_RUN}" = "true" ]; then
        log_warn "[DRY-RUN] Would execute: $*"
        return 0
    else
        eval "$@"
    fi
}

# 权限检查
check_root() {
    if [ "$EUID" -ne 0 ]; then
        log_error "Please run as root or use sudo"
        exit 1
    fi
}

# 帮助文档头部
print_header() {
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE}   MiniSurvey Operation Script - $1 ${NC}"
    echo -e "${BLUE}================================================${NC}"
}
