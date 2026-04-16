#!/bin/bash

# scripts/update_nginx_config.sh
# 简化版：仅执行 Nginx 配置文件的复制与重载
# 依赖：此脚本应位于项目根目录的 scripts/ 子目录下

# 1. 确定源文件路径 (基于脚本所在位置自动推导)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NGINX_CONF_SRC="$PROJECT_ROOT/nginx/nginx.conf"
SITE_CONF_SRC="$PROJECT_ROOT/nginx/minisurvey.conf"

# 2. 定义目标路径 (固定)
NGINX_CONF_DEST="/etc/nginx/nginx.conf"
SITE_CONF_AVAIL="/etc/nginx/sites-available/minisurvey.conf"
SITE_CONF_ENAB="/etc/nginx/sites-enabled/minisurvey.conf"

echo ">>> Updating Nginx Configuration..."
echo "Source: $PROJECT_ROOT/nginx"

# 3. 检查源文件
if [ ! -f "$NGINX_CONF_SRC" ] || [ ! -f "$SITE_CONF_SRC" ]; then
    echo "Error: Source config files not found in $PROJECT_ROOT/nginx/"
    exit 1
fi

# 4. 复制文件 (强制覆盖)
echo "-> Copying nginx.conf to $NGINX_CONF_DEST"
sudo cp -f "$NGINX_CONF_SRC" "$NGINX_CONF_DEST"

echo "-> Copying minisurvey.conf to $SITE_CONF_AVAIL"
sudo cp -f "$SITE_CONF_SRC" "$SITE_CONF_AVAIL"

# 5. 创建软链接
echo "-> Linking sites-enabled"
sudo ln -sf "$SITE_CONF_AVAIL" "$SITE_CONF_ENAB"

# 6. 测试并重载
echo "-> Testing Nginx config..."
if sudo nginx -t; then
    echo "-> Reloading Nginx service..."
    sudo systemctl reload nginx
    echo ">>> Success: Nginx updated and reloaded."
else
    echo ">>> Error: Nginx config test failed!"
    exit 1
fi
