# 阶段一：构建环境，使用 node:18-slim 镜像，并命名为 builder 阶段
FROM node:18-slim AS builder

# 设置构建阶段的工作目录为 /builder
WORKDIR /builder

# 将本地的 web 目录（前端代码）复制到容器内的 /builder/web/ 目录
COPY web/ /builder/web/
# 将本地的 server 目录（后端代码）复制到容器内的 /builder/server/ 目录
COPY server/ /builder/server/

# 执行一系列构建命令：
# 1. sed: 修改 Debian 软件源为清华大学镜像源，加快 apt 安装速度
# 2. npm config: 设置 npm 镜像源为国内镜像 (npmmirror)，加快依赖安装速度
# 3. cd /builder/web: 进入前端目录，安装依赖 (npm install) 并执行构建 (npm run build-only)
# 4. cd /builder/server: 进入后端目录，安装依赖 (npm install) 并执行构建 (npm run build)
RUN sed -i 's/deb.debian.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apt/sources.list.d/debian.sources && \
    npm config set registry https://registry.npmmirror.com && \
    cd /builder/web && npm install && npm run build-only && \
    cd /builder/server && npm install && npm run build


# 阶段二：生产运行环境，基于 node:18-slim 镜像
FROM node:18-slim

# 设置运行阶段的工作目录为 /mini-survey
WORKDIR /mini-survey

# 更新 apt 软件源缓存，并安装生产环境所需的工具：
# - curl: 用于健康检查和网络测试
# - vim: 用于容器内临时编辑文件
# - git: 某些依赖可能需要 git
# 最后清理 apt 缓存文件，减小镜像体积
# 注意：已移除 nginx，改用宿主机 Nginx 反向代理
RUN apt-get update && apt-get install -y curl vim git && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 从 builder 阶段复制构建好的前端静态文件 (dist) 到当前工作目录 (/mini-survey/web/dist/)
COPY --from=builder /builder/web/dist/ /mini-survey/web/dist/
# 从 builder 阶段复制构建好的后端代码 (dist) 到当前工作目录 (/mini-survey/server/dist/)
COPY --from=builder /builder/server/dist/ /mini-survey/server/dist/
# 从 builder 阶段复制后端项目的 node_modules 依赖包 (避免在生产环境重新安装)
COPY --from=builder /builder/server/node_modules/ /mini-survey/server/node_modules/
# 从 builder 阶段复制后端的 public 静态资源目录
COPY --from=builder /builder/server/public/ /mini-survey/server/public/
# 从 builder 阶段复制 package.json 和 .env 配置文件
COPY --from=builder /builder/server/package*.json /builder/server/.env* /mini-survey/server/
# 复制本地的启动脚本 docker-run.sh 到容器工作目录
COPY docker-run.sh /mini-survey/docker-run.sh

# 声明容器运行时监听的端口为 8080
EXPOSE 8080

# 容器启动时执行的默认命令：运行 shell 脚本 docker-run.sh
# 该脚本通常负责启动 Nginx 服务和 Node.js 应用
CMD ["sh","docker-run.sh"]
