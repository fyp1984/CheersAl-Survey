#!/bin/bash

# check_services.sh - 系统检查脚本
# 存放路径: /home/FYP/MiniSurvey/scripts/check_services.sh

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
DOCKER_COMPOSE_FILE="$PROJECT_ROOT/docker-compose.yaml"

usage() {
    echo "Usage: $0"
}

print_header "System Health Check"

# 1. 服务状态检查
log_info ">>> Checking Docker Containers..."
# 通过 compose service 获取容器 ID（仅应用容器）
APP_CID=$(docker compose -f "$DOCKER_COMPOSE_FILE" ps -q app 2>/dev/null)
APP_STATUS=""
if [ -n "$APP_CID" ]; then
  APP_STATUS=$(docker inspect --format '{{.State.Status}}' "$APP_CID" 2>/dev/null)
fi
if [ "$APP_STATUS" = "running" ]; then
  log_info "Container app is RUNNING"
else
  log_error "Container app is NOT running (Status: $APP_STATUS)"
fi

# 2. 应用健康检查
log_info ">>> Checking App Health API..."
HEALTH_URL="http://localhost:8081/api/health"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL")
if [ "$HTTP_CODE" -eq 200 ]; then
    log_info "App Health Check PASSED (200 OK)"
else
    log_error "App Health Check FAILED (Code: $HTTP_CODE)"
fi

# 3. 数据库连接测试（在 app 容器内部进行 DNS 和 TCP 测试）
log_info ">>> Checking Host MongoDB Connectivity (from app container)..."
if [ -n "$APP_CID" ]; then
  # DNS 解析测试到宿主机网关
  if docker exec "$APP_CID" getent hosts host.docker.internal >/dev/null 2>&1; then
    log_info "DNS resolve for 'host.docker.internal' succeeded"
  else
    log_error "DNS resolve for 'host.docker.internal' failed"
  fi
  # TCP 端口测试（使用 bash 的 /dev/tcp）
  if docker exec "$APP_CID" bash -lc 'echo > /dev/tcp/host.docker.internal/27017' >/dev/null 2>&1; then
    log_info "MongoDB port 27017 is OPEN (inside app container to host)"
  else
    log_error "MongoDB port 27017 is CLOSED (inside app container to host)"
  fi
else
  log_warn "App container not found, skipping internal connectivity test"
fi

# 4. 资源监控
log_info ">>> Checking System Resources..."
# 磁盘
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | tr -d '%')
if [ "$DISK_USAGE" -gt 85 ]; then
    log_warn "Disk usage is high: ${DISK_USAGE}%"
else
    log_info "Disk usage: ${DISK_USAGE}% (OK)"
fi

# 内存
if command -v free >/dev/null 2>&1; then
    MEM_USAGE=$(free | grep Mem | awk '{print $3/$2 * 100.0}' | awk '{print int($1)}')
    if [ "$MEM_USAGE" -gt 85 ]; then
        log_warn "Memory usage is high: ${MEM_USAGE}%"
    else
        log_info "Memory usage: ${MEM_USAGE}% (OK)"
    fi
else
    log_info "Memory check skipped ('free' command not found on macOS)"
fi

# 5. 日志文件检查
log_info ">>> Checking Log Files..."
# 检查以 app 开头的日志文件 (兼容 app.log, app-2026-01-01.log 等)
LOG_FILE_PATTERN="$LOG_DIR/app*.log"
if ls $LOG_FILE_PATTERN 1> /dev/null 2>&1; then
    log_info "App log file(s) found."
else
    log_warn "App log file not found at $LOG_FILE_PATTERN"
fi

log_info "System check completed."
