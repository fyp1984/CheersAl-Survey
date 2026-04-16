#!/bin/bash

# restart_all.sh - 综合重启脚本
# 存放路径: /home/FYP/MiniSurvey/scripts/restart_all.sh

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

SCRIPTS_DIR="$(dirname "${BASH_SOURCE[0]}")"

usage() {
    echo "Usage: $0 [--force]"
}

FORCE=false
if [ "$1" == "--force" ]; then
    FORCE=true
fi

print_header "System Full Restart"

log_warn "Starting full system restart sequence..."

# 0. 同步环境配置 (已移除 diagnose_and_fix.sh)
# bash "$SCRIPTS_DIR/diagnose_and_fix.sh" >/dev/null 2>&1 || true

# 1. 停止服务
log_info "Step 1: Stopping services..."
bash "$SCRIPTS_DIR/start_service.sh" stop

# 2. 数据库维护 (可选: 备份)
if [ "$FORCE" = "true" ]; then
    log_info "Step 2: Performing database backup (Force mode)..."
    bash "$SCRIPTS_DIR/host_db_ops.sh" backup
fi

# 3. 启动服务
log_info "Step 3: Starting services..."
bash "$SCRIPTS_DIR/start_service.sh" start

# 4. Nginx 重载
log_info "Step 4: Reloading Nginx..."
if [ "$EUID" -eq 0 ]; then
    bash "$SCRIPTS_DIR/nginx_control.sh" reload
else
    # 尝试使用 sudo 自动执行，如果配置了免密 sudo，这将生效
    if sudo -n true 2>/dev/null; then
        log_info "Running Nginx reload with sudo..."
        sudo bash "$SCRIPTS_DIR/nginx_control.sh" reload
    else
        log_warn "Root privileges required for Nginx reload."
        log_warn "Trying interactive sudo (you may need to enter password)..."
        if sudo bash "$SCRIPTS_DIR/nginx_control.sh" reload; then
            log_info "Nginx reload successful."
        else
            log_error "Failed to reload Nginx. Please run manually: sudo bash $SCRIPTS_DIR/nginx_control.sh reload"
        fi
    fi
fi

# 5. 最终检查
log_info "Step 5: Final system check..."
sleep 10
bash "$SCRIPTS_DIR/check_services.sh"

log_info "Full restart sequence completed."
