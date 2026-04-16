# MiniSurvey 全面技术架构分析文档 (Technical Architecture Document)

**版本 (Version)**: 1.0  
**日期 (Date)**: 2026-01-10  
**状态 (Status)**: 已归档 (Archived)

---

## 1. 工程结构分析 (Project Structure Analysis)

本工程采用 **Monorepo** 结构，统一管理前端 (`web`) 和后端 (`server`) 代码，辅以运维脚本 (`scripts`) 和环境配置 (`nginx`, `docker`)。

### 1.1 目录结构概览 (Directory Structure)

```text
MiniSurvey/
├── web/                  # [Frontend] 前端工程主目录 (Vue 3)
│   ├── src/              # 源代码
│   │   ├── management/   # 管理端应用 (B端：问卷设计、数据分析)
│   │   └── render/       # 投放端应用 (C端：问卷填写)
│   ├── vite.config.ts    # 构建配置 (多页应用 MPA)
│   └── package.json      # 前端依赖描述
├── server/               # [Backend] 后端工程主目录 (NestJS)
│   ├── src/              # 源代码
│   │   ├── modules/      # 业务模块 (Survey, Auth, User...)
│   │   ├── models/       # 数据库实体定义 (TypeORM Entities)
│   │   └── app.module.ts # 根模块配置
│   ├── nest-cli.json     # NestJS CLI 配置
│   └── package.json      # 后端依赖描述
├── nginx/                # [Nginx] 反向代理配置
│   ├── nginx.conf        # 主配置
│   └── minisurvey.conf   # 站点配置 (docker.dlithink.com)
├── scripts/              # [DevOps] 运维自动化脚本
│   ├── deploy_scp.sh     # 部署脚本
│   └── start_service.sh  # 服务管理脚本
├── logs/                 # [Logs] 运行日志目录
├── .env                  # 全局环境变量配置
├── docker-compose.yaml   # 容器编排文件
└── Dockerfile            # 容器构建文件
```

### 1.2 主要技术文件统计 (Key Files Statistics)

| 类型 (Type) | 扩展名 (Extension) | 主要用途 (Usage) | 数量级 (Est. Count) |
| :--- | :--- | :--- | :--- |
| **TypeScript** | `.ts` | 前后端业务逻辑、类型定义 | > 500 |
| **Vue Component** | `.vue` | 前端 UI 组件、页面 | > 100 |
| **Styles** | `.scss` | 样式文件 | > 50 |
| **Shell Script** | `.sh` | 自动化运维脚本 | ~10 |
| **Config** | `.json/.yaml/.conf` | 项目配置、依赖、部署配置 | ~15 |

---

## 2. 前端技术架构 (Frontend Architecture)

前端采用 **Vue 3 + Vite** 的现代技术栈，通过 **MPA (多页应用)** 模式同时构建管理端和投放端。

### 2.1 核心技术栈 (Tech Stack)

| 技术项 (Item) | 名称/版本 (Name/Version) | 说明 (Description) |
| :--- | :--- | :--- |
| **Framework** | Vue 3.4.15 | 渐进式 JavaScript 框架 |
| **Build Tool** | Vite 5.1.4 | 下一代前端构建工具 |
| **Language** | TypeScript | 强类型 JavaScript 超集 |
| **State Management** | Pinia 2.2.7 | 新一代 Vue 状态管理库 |
| **Router** | Vue Router 4.2.5 | 路由管理器 |
| **UI Library** | Element Plus 2.8.5 | 基于 Vue 3 的组件库 |
| **Visualization** | ECharts 5.5.0 | 数据可视化图表库 |
| **Rich Text** | WangEditor 5.1 | 富文本编辑器 |
| **Logic Flow** | LogicFlow 2.0.0 | 流程图编辑框架 (用于问卷逻辑设计) |

### 2.2 应用模块划分 (Application Modules)

前端工程通过 `vite-plugin-virtual-mpa` 插件划分为两个独立的单页应用 (SPA)：

#### A. 管理端 (Management)
*   **入口 (Entry)**: [web/src/management/main.ts](file:///Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/MiniSurvey/web/src/management/main.ts)
*   **访问地址 (URL)**: `http://docker.dlithink.com/` (生产环境)
*   **核心模块 (Core Modules)**:
    *   **Login**: 用户注册、登录、验证码校验。
    *   **List**: 问卷列表管理、回收站、团队协作空间。
    *   **Edit**: 问卷编辑器（题目设计、逻辑编排、外观设置）。
    *   **Analysis**: 数据报表、统计图表、数据导出。
    *   **Publish**: 渠道投放管理、链接/二维码生成。

#### B. 投放端 (Render)
*   **入口 (Entry)**: [web/src/render/main.ts](file:///Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/MiniSurvey/web/src/render/main.ts)
*   **访问地址 (URL)**: `http://docker.dlithink.com/minisurvey/render/`
*   **核心模块 (Core Modules)**:
    *   **RenderPage**: 问卷解析与渲染引擎。
    *   **Success/Error**: 提交结果反馈页面。

### 2.3 组件交互结构 (Component Interaction)
*   **Base Components**: 封装通用的 `BaseList` (列表)、`MaterialGroup` (物料组)。
*   **Business Components**: 针对问卷业务封装的 `QuestionEdit` (题目编辑)、`AnalysisPage` (图表展示)。
*   **Store Interaction**: 使用 Pinia 管理 `user` (用户信息)、`survey` (当前问卷状态)、`workspace` (团队信息)。

---

## 3. 后端服务架构 (Backend Architecture)

后端基于 **NestJS** 框架构建，采用模块化设计，提供 RESTful API 服务。

### 3.1 核心技术栈 (Tech Stack)

| 技术项 (Item) | 名称/版本 (Name/Version) | 说明 (Description) |
| :--- | :--- | :--- |
| **Framework** | NestJS 10.x | 用于构建高效、可扩展的 Node.js 服务器端应用 |
| **Language** | TypeScript | 强类型开发体验 |
| **Database** | MongoDB | NoSQL 文档数据库 |
| **ORM** | TypeORM 0.3.19 | 对象关系映射 (MongoDB Driver) |
| **API Docs** | Swagger | 接口文档自动生成 |
| **Auth** | JWT (JSON Web Token) | 无状态身份认证 |
| **Storage** | Multer + OSS | 文件上传 (支持本地/阿里云/七牛/MinIO) |

### 3.2 数据库连接配置 (Database Configuration)
*   **类型**: MongoDB
*   **连接方式**: 通过 `TypeORMModule.forRootAsync` 动态配置。
*   **配置来源**: [.env](file:///Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/MiniSurvey/.env) 文件中的 `MINI_SURVEY_MONGO_URL`。
*   **实体模型 (Entities)**:
    *   `SurveyMeta`: 问卷元数据 (标题、描述)。
    *   `SurveyConf`: 问卷配置 (结构、题目数据)。
    *   `SurveyResponse`: 答卷数据 (用户提交内容)。
    *   `User`: 用户账户信息。
    *   `Workspace`: 团队空间。

### 3.3 核心 API 模块 (API Modules)
后端服务通过 `AppModule` 聚合了以下主要功能模块：

1.  **AuthModule**: `/api/auth` - 处理登录、注册、验证码、Token 校验。
2.  **SurveyModule**: `/api/survey` - 问卷的 CRUD、发布、统计分析。
3.  **SurveyResponseModule**: `/api/surveyResponse` - 答卷提交、数据收集、加密处理。
4.  **UserModule**: `/api/user` - 用户信息管理。
5.  **FileModule**: `/api/file` - 图片/文件上传服务。
6.  **WorkspaceModule**: `/api/workspace` - 多人协作与团队管理。

---

## 4. 系统交互流程 (System Interaction)

### 4.1 前后端交互时序图 (Interaction Sequence Diagram)

```mermaid
sequenceDiagram
    participant User as 用户 (Browser)
    participant Nginx as Nginx Proxy
    participant NestJS as Backend (Node.js)
    participant DB as MongoDB

    %% 页面访问流程
    User->>Nginx: 访问 http://docker.dlithink.com/
    Nginx->>NestJS: 代理请求 (Static Assets)
    NestJS-->>User: 返回 index.html (Vue App)

    %% 登录流程
    User->>Nginx: POST /api/auth/login
    Nginx->>NestJS: Proxy Pass /api/auth/login
    NestJS->>DB: 查询用户信息
    DB-->>NestJS: 返回 User Data
    NestJS-->>User: 返回 JWT Token

    %% 业务操作流程 (如创建问卷)
    User->>Nginx: POST /api/survey/create (Header: Bearer Token)
    Nginx->>NestJS: Proxy Pass
    NestJS->>NestJS: Validate Token (Guard)
    NestJS->>DB: Insert Survey Document
    DB-->>NestJS: Success
    NestJS-->>User: 返回 Survey ID
```

### 4.2 数据流向 (Data Flow)
1.  **请求入口 (Ingress)**: 所有请求首先到达 **Host Nginx** (端口 80)。
2.  **反向代理 (Reverse Proxy)**: Nginx 根据路径将 API 请求 (`/minisurvey/api/*`) 和静态资源请求 (`/*`) 转发至 **Docker 容器** (端口 8081)。
3.  **应用处理 (Application Processing)**: 容器内的 **NestJS** 应用：
    *   对于 API 请求：路由到对应的 Controller，经 Service 处理业务逻辑，通过 TypeORM 读写 MongoDB。
    *   对于页面请求：`ServeStaticModule` 负责返回 `public/` 目录下的静态文件 (HTML/JS/CSS)。

---

## 5. 部署配置说明 (Deployment Configuration)

### 5.1 运行环境要求 (Environment Requirements)
*   **OS**: Linux (Ubuntu/CentOS) / macOS
*   **Docker**: Engine 20.10+
*   **Docker Compose**: v2.x
*   **Database**: MongoDB 4.4+ (通常使用外部服务或独立容器)

### 5.2 端口映射关系 (Port Mapping)

| 服务组件 (Component) | 容器端口 (Container Port) | 宿主机端口 (Host Port) | 说明 (Description) |
| :--- | :--- | :--- | :--- |
| **Backend App** | 8080 | 8081 | 主应用服务 (API + Static Web) |
| **Backend App** | 3001 | 3001 | 备用/调试端口 |
| **Nginx** | - | 80 | 外部访问入口 |

### 5.3 依赖服务配置 (.env)

| 变量名 (Variable) | 示例值 (Example) | 说明 (Description) |
| :--- | :--- | :--- |
| `SERVER_IP` | `62.234.210.100` | 部署目标服务器 IP |
| `APP_ROOT_DIR` | `/home/FYP/MiniSurvey` | 服务器端应用部署路径 |
| `MINI_SURVEY_MONGO_URL` | `mongodb://user:pass@ip:port/db` | MongoDB 连接字符串 |
| `MINI_SURVEY_JWT_SECRET` | `secret_key` | JWT 加密密钥 |

### 5.4 典型部署流程 (Deployment Workflow)

1.  **本地构建与推送 (Local Build & Push)**:
    使用 [scripts/deploy_scp.sh](file:///Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/MiniSurvey/scripts/deploy_scp.sh) 脚本，将本地代码同步至服务器，并推送 Nginx 配置。
    ```bash
    ./scripts/deploy_scp.sh
    ```

2.  **服务器端启动 (Server Start)**:
    在服务器上使用 [scripts/start_service.sh](file:///Users/FYP/Documents/WorkSpace/Trae/MiniSurvey/MiniSurvey/scripts/start_service.sh) 脚本，基于 Docker Compose 构建镜像并启动容器。
    ```bash
    ./scripts/start_service.sh upgrade  # 构建并启动
    ```

3.  **Nginx 接入 (Nginx Integration)**:
    宿主机 Nginx 加载 `nginx/minisurvey.conf`，接管 80 端口流量并转发至 Docker 容器的 8081 端口。
