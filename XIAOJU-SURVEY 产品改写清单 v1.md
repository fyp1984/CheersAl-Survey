**（基于源码 + 生产运维文档的全视角改写清单）**

> 版本定位：
> **v1 = 改写可行性清单（What to change）**
> 不涉及具体改法（How），用于：
>
> * 产品更名 / 白标化
> * 商业化对外交付
> * 后续技术改造任务拆解

---

## 一、总体技术架构认知（改写边界的前提）

### 1.1 技术栈事实（不可随意动）

| 层级  | 技术                        | 备注                              |
| --- | ------------------------- | ------------------------------- |
| 前端  | SPA，多入口 HTML              | `management.html / render.html` |
| 后端  | NestJS + TypeORM（MongoDB） | 强依赖 ConfigModule                |
| 数据库 | MongoDB（认证开启）             | 生产已验证                           |
| 网关  | Nginx                     | 多入口 SPA 路由                      |
| 进程  | PM2                       | 强依赖脚本注入 env                     |
| 鉴权  | JWT                       | 对 env 极其敏感                      |

👉 **结论**：
**改写必须是“标识级 / 文案级 / 配置级”，不能破坏架构级假设**。

---

## 二、前端改写清单（Web / B 端 / C 端）

### 2.1 页面级改写（高优先级）

#### ① 管理后台（B 端）

涉及入口：

```text
/web/dist/management.html
/web/src/pages/management/*
```

改写点清单：

* [ ] 页面 Title（浏览器标签）
* [ ] 登录页产品名称文案
* [ ] 登录页 Logo / SVG / PNG
* [ ] 页脚版权信息（如有）
* [ ] 页面中出现的 `xiaoju / 小橘 / survey` 字样

#### ② 问卷填写端（C 端）

涉及入口：

```text
/web/dist/render.html
/web/src/pages/render/*
```

改写点：

* [ ] 问卷顶部品牌名称
* [ ] 默认 favicon
* [ ] 分享页面标题 / 描述（SEO）

---

### 2.2 静态资源与图片

重点目录：

```text
/web/src/assets/
web/dist/assets/
```

改写点：

* [ ] Logo 文件名（避免继续叫 xiaoju）
* [ ] 默认占位图 / loading 图
* [ ] 空状态插画（商业化常被注意）

⚠️ 注意：
**dist 是构建产物，不直接改；必须回到 src 改**

---

### 2.3 前端配置项（隐性品牌）

* [ ] 前端常量文件中的产品名
* [ ] API Base URL 文案提示
* [ ] 错误提示中的品牌词

---

## 三、后端改写清单（Server / API / Auth）

### 3.1 模块与命名层（谨慎）

涉及路径：

```text
/server/src/modules/*
```

建议策略：

* v1 阶段 **不改模块名**
* 只改：

  * 返回给前端的 message
  * 错误提示文案
  * 默认系统名称

原因：
模块名改动 = API 风险指数陡增

---

### 3.2 鉴权与登录相关（重点）

涉及模块：

```text
/modules/auth
```

改写点：

* [ ] 登录失败提示文案（避免“内部错误”）
* [ ] Token 描述文案
* [ ] 验证码提示文案

❗**绝对禁止在 v1 阶段修改：**

* JWT 签发逻辑
* expiresIn 处理方式
* env 变量名

（你已经为这些踩过坑，这是“红线”）

---

### 3.3 API 返回结构中的品牌字段

全局搜索：

```bash
grep -R "xiaoju" -n server/src
grep -R "survey" -n server/src
```

改写点：

* [ ] message 字段
* [ ] 错误码描述
* [ ] 默认系统名称（如 workspace 名）

---

## 四、环境变量与配置改写清单（极高风险区）

### 4.1 **不允许改名的变量（红线）**

以下变量 **在 v1 必须保持完全不变**：

```text
XIAOJU_SURVEY_MONGO_URL
XIAOJU_SURVEY_MONGO_AUTH_SOURCE
XIAOJU_SURVEY_MONGO_DB_NAME
XIAOJU_SURVEY_JWT_SECRET
XIAOJU_SURVEY_JWT_EXPIRES_IN
XIAOJU_SURVEY_RESPONSE_AES_ENCRYPT_SECRET_KEY
```

原因：

* 写死在 `AppModule`
* 写死在 Auth / Plugin 初始化
* 已验证生产稳定

---

### 4.2 可改写为“品牌级变量”的候选（v2）

仅记录，不建议 v1 动：

* [ ] `XIAOJU_SURVEY_*` → `BRAND_SURVEY_*`
* [ ] 抽象为统一 Config Layer

---

## 五、Nginx / 路径 / 域名层改写清单

### 5.1 域名与访问路径

当前事实：

```text
http://IP:8080/management
http://IP:8080/render
```

v1 可改写项：

* [ ] 域名（不改路径）
* [ ] 端口隐藏（8080 → 80 / 443）

v1 不建议：

* ❌ 改 `/management` 路由
* ❌ 合并 HTML 入口

---

### 5.2 静态资源路径

保持事实基线：

```text
/var/www/xiaoju-survey -> web/dist
```

改写清单：

* [ ] 目录名品牌化（v2）
* [ ] 日志文件名品牌化（v2）


### 5.3 MiniSurvey 主入口收敛实践（当前工程做法）

* 生产环境 **80 端口仅承载 MiniSurvey**
* XiaojuSurvey 继续运行在 `:8080`，不通过 80 端口对外暴露
* 不在 80 端口使用 Path（如 `/mini`、`/xiaoju`）区分多个前端应用
* 不修改 MiniSurvey 前端构建产物与资源路径

**最终访问方式**

* MiniSurvey（主产品）：
  `http://<IP>/`
* XiaojuSurvey（对照保留）：
  `http://<IP>:8080/`

---

#### 5.3.1 Nginx 入口配置（MiniSurvey）

```nginx
server {
    listen 80;
    listen [::]:80;
    server_name _;

    # MiniSurvey 前端入口
    location / {
        proxy_pass http://127.0.0.1:8081/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }

    # MiniSurvey 后端 API
    location /api/ {
        proxy_pass http://127.0.0.1:3001/api/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    # 文件下载
    location /exportfile/ {
        proxy_pass http://127.0.0.1:3001/exportfile/;
    }

    # 文件上传
    location /userUpload/ {
        proxy_pass http://127.0.0.1:3001/userUpload/;
    }
}
```

---

#### 5.3.2 配置生效操作

```bash
sudo nginx -t
sudo systemctl reload nginx
```

---

#### 5.3.3 当前约束说明（工程事实）

* MiniSurvey 前端资源使用绝对路径（`/js`、`/css`、`/imgs`）
* 因此 80 端口仅允许承载一个前端应用
* XiaojuSurvey 保留端口访问，不参与 80 端口路由

---

#### 5.3.4 本阶段状态

* MiniSurvey 已成为唯一对外访问入口
* XiaojuSurvey 作为历史对照与回退保留
* Nginx 层改写完成并已在生产环境验证通过

---

## 六、文档与对外交付物改写

### 6.1 运维文档

三份文档中需统一：

* [ ] 产品名称
* [ ] 示例域名
* [ ] 示例截图
* [ ] 对外表述（不再出现 Xiaoju）

但需保留：

* PM2 脚本路径
* 环境变量名（技术事实）

---

### 6.2 对外商业版本必补内容（新增）

* [ ] 产品一句话定义
* [ ] 功能模块对照表
* [ ] SaaS / 私有化部署说明
* [ ] 授权模式说明（账号 / workspace）

---

## 七、我对 v1 的补充建议（非常关键）

### 7.1 改写应分三层推进

1. **视觉与文案层（立即）**
2. **配置抽象层（v2）**
3. **技术品牌解耦（v3）**

你现在处在 **第 1 层刚刚完成生产稳定 → 正确切入点**。

---

### 7.2 v1 的成功判定标准

* 登录、验证码、问卷、发布 **不回归**
* PM2 / Mongo / JWT **零变更**
* 前端用户已无法感知 “Xiaoju”

---

## 八、下一步我可以继续做的事

如果你确认这份 **改写清单 v1**方向 OK，下一步我可以：

1. **输出改写清单 v2（按模块拆任务）**
2. **给你一份“白标化 / SaaS 化路线图”**
3. **直接给出前端 / 后端的改写 diff 建议**
4. **从商业角度反推：哪些地方必须改，哪些是“工程师执念可以不改”**

你可以直接告诉我：
👉 **下一步想从「产品」「技术」「商业」哪一侧先下手**。
