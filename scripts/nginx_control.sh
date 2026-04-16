#!/bin/bash

# nginx_control.sh - Nginx管理脚本
# 存放路径: /home/FYP/MiniSurvey/scripts/nginx_control.sh

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

NGINX_CONF="/etc/nginx/nginx.conf"
SITE_CONF="/etc/nginx/sites-enabled/minisurvey.conf"
ACCESS_LOG="/var/log/nginx/access.log"
ERROR_LOG="/var/log/nginx/error.log"

usage() {
    echo "Usage: $0 [check|reload|analyze|cert]"
}

ACTION=$1

print_header "Nginx Control: $ACTION"

check_root

case $ACTION in
    check)
        log_info "Checking Nginx configuration..."
        dry_run_check "nginx -t"
        ;;
        
    reload)
        log_info "Reloading Nginx..."
        if nginx -t; then
            dry_run_check "systemctl reload nginx"
            log_info "Nginx reloaded"
        else
            log_error "Config check failed, not reloading"
            exit 1
        fi
        ;;
        
    analyze)
        log_info "Analyzing Nginx logs (Last 50 lines)..."
        echo "--- Error Log ---"
        tail -n 20 "$ERROR_LOG"
        echo "--- Access Log (500/502/504 Errors) ---"
        grep -E "HTTP/1.[01]\" 50[024]" "$ACCESS_LOG" | tail -n 20
        ;;
        
    cert)
        # 简单的证书检查，假设使用 Let's Encrypt
        log_info "Checking SSL certificates..."
        if command -v certbot &> /dev/null; then
            dry_run_check "certbot certificates"
        else
            log_warn "Certbot not installed"
        fi
        ;;
        
    *)
        usage
        exit 1
        ;;
esac
