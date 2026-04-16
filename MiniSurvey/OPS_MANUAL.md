# MiniSurvey 运维手册 (OPS_MANUAL) v3.1

> **最后更新日期**: 2026-01-08
> **适用环境**: 生产环境 (Host MongoDB + Docker App)
> **文档状态**: 现行有效

## 1. 项目架构概述

本项目采用 **混合部署架构**，以优化性能并降低数据持久化风险。

*   **应用服务 (Docker)**:
    *   `app`: NestJS 后端服务，运行在 Docker 容器中。
    *   `nginx`: 反向代理 (可选，或使用宿主机 Nginx)，负责 SSL 卸载和静态资源服务。
    *   **网络模式**: Docker Bridge 网络，通过 `host.docker.internal` 访问宿主机服务。

*   **数据服务 (Host)**:
    *   **MongoDB**: 直接运行在宿主机操作系统上 (Systemd 管理)，监听 27017 端口。
    *   **优势**: 避免容器文件系统性能损耗，简化备份恢复，数据更安全。

## 2. 目录结构说明

```text
MiniSurvey/
├── .env                  # [关键] 生产环境配置文件 (包含数据库凭证、密钥等)
├── docker-compose.yaml   # 容器编排文件 (仅定义 app 服务)
├── docker-run.sh         # 容器启动入口脚本
├── Dockerfile            # 应用镜像构建文件
├── logs/                 # 应用与操作日志目录
│   ├── app-YYYY-MM-DD.log # [更新] NestJS 应用日志 (按日轮转)
│   └── operation.log     # 运维脚本操作日志
├── nginx/                # Nginx 配置目录
├── OPS_MANUAL.md         # 本运维手册
├── scripts/              # [核心] 运维脚本工具集
│   ├── check_services.sh # 健康检查脚本
│   ├── common.sh         # 公共函数库
│   ├── deploy_scp.sh     # 远程发布脚本
│   ├── host_db_ops.sh    # 宿主机数据库管理脚本
│   ├── nginx_control.sh  # Nginx 管理脚本
│   ├── restart_all.sh    # 一键重启脚本
│   └── start_service.sh  # 服务启停控制脚本
└── server/               # 后端源码目录
```

## 3. 环境配置 (.env)

生产环境必须存在 `.env` 文件，且包含以下关键配置：

```properties
# 数据库配置 (指向宿主机)
MINI_SURVEY_MONGO_URL="mongodb://minisurvey_app:StrongPassword123!@host.docker.internal:27017/minisurvey?authSource=minisurvey"
MINI_SURVEY_MONGO_AUTH_SOURCE="minisurvey"

# 应用配置
PORT=8080
NODE_ENV=production

# 部署配置 (deploy_scp.sh 使用)
SERVER_IP="1.2.3.4"
SERVER_USER="FYP"
SSH_PORT="22"
APP_ROOT_DIR="/home/FYP/MiniSurvey"
LOG_DIR="/home/FYP/MiniSurvey/logs"
```

## 4. 运维脚本详解

所有脚本位于 `scripts/` 目录下，建议在项目根目录或 scripts 目录执行。

### 4.1 服务管理 (`start_service.sh`)
用于管理 Docker 应用容器的生命周期。

*   **启动服务**: `bash scripts/start_service.sh start`
*   **停止服务**: `bash scripts/start_service.sh stop`
*   **重启服务**: `bash scripts/start_service.sh restart`
*   **升级服务**: `bash scripts/start_service.sh upgrade` (**推荐**)
    *   功能: 重新构建 Docker 镜像并启动，适用于代码更新后的发布。
*   **查看状态**: `bash scripts/start_service.sh status`

### 4.2 系统检查 (`check_services.sh`)
全方位的健康检查工具。

*   **执行**: `bash scripts/check_services.sh`
*   **检查项**:
    1.  **容器状态**: 确认 `minisurvey-app` 是否 Running。
    2.  **API 健康**: 调用 `http://localhost:8081/api/health`。
    3.  **数据库连通性**: 从 Docker 容器内部测试能否解析并连接 `host.docker.internal:27017`。
    4.  **系统资源**: 磁盘和内存使用率。
    5.  **日志检查**: 确认 `app-YYYY-MM-DD.log` 是否存在。

### 4.3 宿主机数据库管理 (`host_db_ops.sh`)
**核心脚本**，用于管理宿主机上的 MongoDB 服务及网络访问权限。

*   **服务控制**: start / stop / restart
*   **网络权限**: allow_bridge / deny_bridge (UFW 防火墙控制)
*   **绑定配置**: set_bindip_open (0.0.0.0) / set_bindip_local (127.0.0.1)
*   **数据备份**: `bash scripts/host_db_ops.sh backup --out /path/to/backup`

### 4.4 远程发布 (`deploy_scp.sh`)
用于将本地代码发布到生产服务器，并自动触发服务重建与重启 (开发端执行)。

*   **执行**: `bash scripts/deploy_scp.sh`
*   **流程**:
    1.  同步代码与配置文件 (Rsync/SCP)。
    2.  推送 Nginx 配置并重载 (Remote Exec)。
    3.  **自动执行服务升级**: 远程调用 `start_service.sh upgrade`，重新构建镜像并启动容器。

### 4.5 一键重启 (`restart_all.sh`)
系统级维护脚本，包含停止、备份(可选)、启动、Nginx 重载流程。

## 5. 标准操作流程 (SOP)

### 5.1 首次部署与初始化
1.  **准备数据库**:
    *   安装 MongoDB (Host)。
    *   配置用户 (见 7.1 章节)。
    *   配置网络: `bash scripts/host_db_ops.sh allow_bridge` 和 `set_bindip_open`。
2.  **一键发布**: 本地执行 `bash scripts/deploy_scp.sh`。
    *   该脚本会自动同步代码、配置 Nginx 并启动应用。
3.  **应用初始化**: 见 8.2 章节。

### 5.2 版本更新
1.  本地代码修改并测试。
2.  本地执行 `bash scripts/deploy_scp.sh`。
    *   脚本将自动完成代码上传、镜像构建和服务重启。
    *   请留意终端输出的健康检查结果。

## 6. 故障排查矩阵

| 故障现象 | 检查命令 | 解决方案 |
| :--- | :--- | :--- |
| **Container exited** | `docker logs minisurvey-app` | 检查 `docker-run.sh` 权限；检查 `.env` 变量 |
| **App 502 Bad Gateway** | `check_services.sh` | 等待 NestJS 启动 (约 30-60s)；检查日志报错 |
| **Mongo Connection Timeout** | `host_db_ops.sh status` | 执行 `allow_bridge`；检查 `bindIp` |
| **Log Permission Denied** | `ls -l logs/` | 运行 `start_service.sh upgrade` (包含自动权限修复) |

## 7. 安全与维护

### 7.1 MongoDB 安全
生产环境必须启用鉴权 (`security.authorization: enabled`)。忘记密码时使用 `host_db_ops.sh` 停止服务并修改配置进入维护模式。

### 7.2 日志轮转
应用日志已配置为按日轮转，格式为 `app-YYYY-MM-DD.log`，保留最近 7 天。

---

## 8. 应用层运维与初始化指南 (新增)

### 8.1 应用健康与日志监测
在服务启动后，应通过以下方式确认应用层的实际可用性：

1.  **API 健康探针 (互联网端)**:
    ```bash
    # 通过域名访问 (经过 Nginx 反向代理)
    curl -v http://docker.dlithink.com/minisurvey/api/health
    # 预期输出: 200 OK
    ```
2.  **实时日志观测**:
    ```bash
    # 动态查看今日日志
    tail -f logs/app-$(date +%Y-%m-%d).log
    ```
    *   **正常标志**: 出现 `[INFO] Nest application successfully started`。
    *   **异常标志**: 搜索关键字 `Error`, `Exception`, `MongoServerError`。

### 8.2 数据库初始化 (冷启动)
由于系统设计为**空库启动**，没有预置的 SQL 脚本或 Seed 数据。初始化流程如下：

1.  **确认服务就绪**: 确保 8.1 中的健康检查通过。
2.  **注册首个用户**:
    *   该系统**不需要**预置管理员账号。
    *   打开浏览器访问: `http://docker.dlithink.com/`。
    *   点击 "注册" 按钮，输入用户名、密码和验证码完成注册。
    *   **注意**: 首个注册用户即为系统的第一个有效租户，拥有创建问卷、管理工作空间的完整权限。
3.  **验证数据库写入**:
    *   注册成功后，登录服务器检查 MongoDB 数据：
        ```bash
        mongosh -u minisurvey_app -p StrongPassword123! --authenticationDatabase minisurvey
        use minisurvey
        db.user.find().pretty()
        ```
    *   应能看到刚才注册的用户记录。

### 8.3 冒烟测试流程 (Smoke Test)
每次版本发布后，建议执行以下最小闭环测试：

1.  **登录**: 使用已有账号登录系统。
2.  **创建**: 点击 "创建问卷" -> 选择 "空白问卷"。
3.  **编辑**: 修改标题，添加一个题目，点击 "保存"。
4.  **发布**: 点击 "发布"，获取问卷链接。
5.  **填写**: 在新窗口打开链接，模拟用户提交一份答卷。
6.  **统计**: 回到管理后台，确认 "回收量" 增加 1，且能查看详情。

如果以上步骤均流畅无报错，则视为**应用层功能正常**。
