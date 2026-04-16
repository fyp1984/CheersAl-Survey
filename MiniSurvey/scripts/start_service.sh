#!/bin/bash

# start_service.sh - 服务管理脚本
# 存放路径: /home/FYP/MiniSurvey/scripts/start_service.sh

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

DOCKER_COMPOSE_FILE="$PROJECT_ROOT/docker-compose.yaml"

usage() {
    echo "Usage: $0 [start|stop|restart|upgrade|status]"
}

check_app_health() {
    if [ "${DRY_RUN}" != "true" ]; then
        log_info "Waiting for health check (up to 90s)..."
        HEALTH_URL="http://localhost:8081/api/health"
        OK=false
        for i in 1 2 3 4 5 6 7 8 9; do
          sleep 10
          CODE=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL")
          if [ "$CODE" -eq 200 ]; then
            OK=true
            break
          else
            log_warn "Health not ready (code=$CODE), retry $i/9"
          fi
        done
        if [ "$OK" = true ]; then
          log_info "App Health Check PASSED (200 OK)"
        else
          log_warn "App Health Check FAILED after retries"
        fi
        source "$(dirname "${BASH_SOURCE[0]}")/check_services.sh" > /dev/null || true
    fi
}

ACTION=$1
if [ -z "$ACTION" ]; then
    ACTION="start"
fi

print_header "Service Management: $ACTION"

case $ACTION in
    start)
        log_info "Starting services..."
        # 依赖检查在 compose 中已定义 (depends_on)
        # 启动超时处理由 docker compose 默认机制或 healthcheck 处理
        CMD="docker compose --env-file $ENV_FILE -f $DOCKER_COMPOSE_FILE up -d"
        dry_run_check "$CMD"
        
        check_app_health
        ;;
    stop)
        log_info "Stopping services..."
        CMD="docker compose --env-file $ENV_FILE -f $DOCKER_COMPOSE_FILE down"
        dry_run_check "$CMD"
        ;;
    restart)
        log_info "Restarting services..."
        $0 stop
        sleep 5
        $0 start
        ;;
    upgrade)
        log_info "Upgrading services (Rebuild + Start)..."
        CMD="docker compose --env-file $ENV_FILE -f $DOCKER_COMPOSE_FILE up -d --build"
        dry_run_check "$CMD"
        check_app_health
        ;;
    status)
        log_info "Checking services status..."
        source "$(dirname "${BASH_SOURCE[0]}")/check_services.sh"
        ;;
    *)
        usage
        exit 1
        ;;
esac
