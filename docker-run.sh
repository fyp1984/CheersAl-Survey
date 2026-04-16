#! /bin/bash 

# 修复日志权限 (确保宿主机用户可读)
# 容器内的 /home/FYP/MiniSurvey/logs 挂载了宿主机的 logs 目录
if [ -d "/home/FYP/MiniSurvey/logs" ]; then
    echo 'Fixing log permissions...'
    chmod -R 755 /home/FYP/MiniSurvey/logs
    # 尝试设置文件可读 (对于已存在的文件)
    find /home/FYP/MiniSurvey/logs -type f -exec chmod 644 {} \;
fi

# 启动后端服务
# 使用容器内路径，匹配 Dockerfile 的 WORKDIR /mini-survey
cd /mini-survey/server
npm run start:prod
