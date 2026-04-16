# 配置项交叉引用报告（标准化清理前置审计）

## 目标
- 统一工程配置管理，仅保留 `.env` 为基准配置文件
- 删除冗余构建/环境文件：`docker-compose.build.yaml`、`.env.prod`、`Dockerfile.full`、`Dockerfile.prod`
- 清除环境配置中以 `XIAOJU_SURVEY_` 开头的配置项（并在代码层提供兼容）

## 工程范围与发现

### 环境/构建文件
- 存在的 `.env*`：
  - MiniSurvey/.env
  - MiniSurvey/.env.prod
  - MiniSurvey/MiniSurvey/.env
- Dockerfile 文件：
  - MiniSurvey/Dockerfile
  - MiniSurvey/Dockerfile.prod
  - MiniSurvey/Dockerfile.full
- Compose 文件：
  - MiniSurvey/docker-compose.yaml
  - MiniSurvey/docker-compose.build.yaml

### XIAOJU_SURVEY_ 配置项引用分布
- MiniSurvey/.env.prod：
  - XIAOJU_SURVEY_LOGGER_FILENAME
  - XIAOJU_SURVEY_MONGO_URL
  - XIAOJU_SURVEY_MONGO_AUTH_SOURCE
- MiniSurvey/docker-compose.yaml：
  - XIAOJU_SURVEY_MONGO_URL
  - XIAOJU_SURVEY_MONGO_AUTH_SOURCE
  - XIAOJU_SURVEY_LOGGER_FILENAME
- 代码引用（需兼容处理或迁移）：
  - server/src/app.module.ts：XIAOJU_SURVEY_MONGO_URL、XIAOJU_SURVEY_MONGO_AUTH_SOURCE、XIAOJU_SURVEY_LOGGER_FILENAME、XIAOJU_SURVEY_RESPONSE_AES_ENCRYPT_SECRET_KEY
  - server/src/modules/auth/controllers/auth.controller.ts：XIAOJU_SURVEY_JWT_SECRET、XIAOJU_SURVEY_JWT_EXPIRES_IN
  - server/src/modules/auth/services/auth.service.ts：XIAOJU_SURVEY_JWT_SECRET、XIAOJU_SURVEY_JWT_EXPIRES_IN
  - server/src/modules/surveyResponse/controllers/clientEncrpt.controller.ts：XIAOJU_SURVEY_HTTP_DATA_ENCRYPT_TYPE
  - server/src/guards/__test/authentication.guard.spec.ts（测试文件）：XIAOJU_SURVEY_JWT_SECRET
  - server/scripts/run-local.ts：XIAOJU_SURVEY_MONGO_URL（本地脚本）

## 标准化处理建议

### 待删除文件清单（执行前先备份）
- MiniSurvey/docker-compose.build.yaml
- MiniSurvey/.env.prod
- MiniSurvey/Dockerfile.full
- MiniSurvey/Dockerfile.prod（删除将影响当前 Compose 构建，如需删除需同步修改 Compose 与构建脚本）

### 待修改配置文件（统一采用 `.env`）
- MiniSurvey/.env
  - 补齐生产所需的核心变量（现从 `.env.prod` 迁移）：
    - MINI_SURVEY_MONGO_URL、MINI_SURVEY_MONGO_AUTH_SOURCE
    - MINI_SURVEY_LOGGER_FILENAME
    - 生产开关/安全相关配置（JWT、加密类型、密钥）
- MiniSurvey/docker-compose.yaml
  - 移除 `XIAOJU_SURVEY_*` 环境项；为关键变量提供默认值以消除 Compose 警告
  - 如保留宿主机 Mongo：确保 `extra_hosts: host.docker.internal:host-gateway` 存在

### 代码兼容与迁移（避免删除后破坏功能）
- 在读取配置处提供双前缀兼容（先读 MINI_SURVEY_*，无则回退 XIAOJU_SURVEY_*）：
  - AppModule（Mongo URL、AUTH_SOURCE、LOGGER、AES 密钥）
  - Auth 模块（JWT_SECRET、JWT_EXPIRES_IN）
  - 加密配置（HTTP_DATA_ENCRYPT_TYPE）
- 测试与本地脚本更新为 MINI 前缀，或保留兼容层

## 验证与回滚
- 验证：
  - `docker compose --env-file MiniSurvey/.env up -d`
  - 容器内 `getent hosts host.docker.internal` 与 `/dev/tcp/host.docker.internal/27017`
  - `curl -I http://localhost:8081/api/health` → 200
  - `ls -l /home/FYP/MiniSurvey/logs/app*.log`
- 回滚：
  - 从备份目录恢复被删除文件与 `.env.prod`
  - 临时恢复 XIAOJU_* 变量于 Compose 与 .env

## 变更记录模板
- 变更人/时间：
- 删除文件：
- 修改文件：
- 代码兼容点：
- 验证结果：

