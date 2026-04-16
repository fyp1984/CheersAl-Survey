下面是一份**可直接用于“技术组知识转移”的 MongoDB 运维操作手册（生产版）**。
内容基于你当前已完成的**真实安装路径、用户模型、systemd 管理方式、数据目录与运维脚本体系**，不是模板，而是**可照着执行的标准文档**。

你可以将其直接保存为 `MongoDB_Production_Ops_Manual.md / .docx / Confluence 页面` 使用。

---

# MongoDB 运维操作手册（生产环境）

> 适用范围：
>
> * Linux（Ubuntu）服务器
> * MongoDB 单实例（可扩展为副本集）
> * systemd 管理
> * 非 root 安全运行
> * 支持日常巡检、监控、排错与交接

---

## 一、总体架构说明

### 1.1 架构概览

```text
┌────────────┐
│   Client   │  mongosh / 应用服务
└─────┬──────┘
      │ 27017
┌─────▼───────────────────────────┐
│        MongoDB 实例              │
│  ┌───────────────────────────┐  │
│  │  mongod  (systemd)         │  │
│  │  运行用户：mongod          │  │
│  └───────────────────────────┘  │
│      │ 数据目录：/data/mongodb   │
│      │ 日志目录：/var/log/mongodb│
└──────┴───────────────────────────┘
```

---

## 二、主机与操作系统信息

### 2.1 主机信息（示例）

| 项目         | 说明                 |
| ---------- | ------------------ |
| 操作系统       | Ubuntu Server      |
| 服务管理       | systemd            |
| MongoDB 端口 | 27017              |
| 时区         | CST                |
| 文件系统       | XFS / ext4（推荐 XFS） |

---

### 2.2 关键系统用户

| 用户     | 用途             |
| ------ | -------------- |
| root   | 系统级管理          |
| mongod | MongoDB 实际运行用户 |
| FYP    | 运维操作用户（执行脚本）   |

> **原则**
>
> * MongoDB **绝不以 root 运行**
> * 运维用户 `FYP` 通过 sudo **最小权限控制 mongod 服务**

---

## 三、MongoDB 安装与版本

### 3.1 MongoDB 二进制路径

| 组件      | 路径                              |
| ------- | ------------------------------- |
| mongod  | `/usr/local/mongodb/bin/mongod` |
| mongosh | `/usr/bin/mongosh`              |

验证方式：

```bash
/usr/local/mongodb/bin/mongod --version
/usr/bin/mongosh --version
```

---

## 四、MongoDB 配置文件说明

### 4.1 主配置文件

```text
/etc/mongod.conf
```

### 4.2 关键配置项（示例）

```yaml
storage:
  dbPath: /data/mongodb

systemLog:
  destination: file
  path: /var/log/mongodb/mongod.log
  logAppend: true

net:
  port: 27017
  bindIp: 127.0.0.1

security:
  authorization: enabled

processManagement:
  fork: false
```

> ⚠️ **注意事项**

* `fork: false`（systemd 必须）
* `dbPath` 必须存在且属主为 `mongod`
* 启用 `authorization` 后必须使用账号登录

---

## 五、目录结构与容量规划

### 5.1 数据目录

```text
/data/mongodb
```

| 项目 | 说明              |
| -- | --------------- |
| 属主 | mongod:mongod   |
| 权限 | 755             |
| 内容 | WiredTiger 数据文件 |

检查命令：

```bash
ls -ld /data/mongodb
du -sh /data/mongodb
```

---

### 5.2 日志目录

```text
/var/log/mongodb
└── mongod.log
```

| 项目 | 说明                |
| -- | ----------------- |
| 属主 | mongod:mongod     |
| 权限 | 755（目录） / 644（文件） |

---

## 六、systemd 服务管理

### 6.1 服务名称

```text
mongod.service
```

### 6.2 服务状态查看

```bash
systemctl status mongod
```

### 6.3 启停与重启

```bash
sudo systemctl start mongod
sudo systemctl stop mongod
sudo systemctl restart mongod
```

### 6.4 查看启动日志

```bash
journalctl -u mongod -n 50 --no-pager
journalctl -u mongod -f
```

---

## 七、数据库连接与访问

### 7.1 本地连接

```bash
mongosh
```

### 7.2 认证连接（生产）

```bash
mongosh -u admin -p --authenticationDatabase admin
```

### 7.3 验证连接状态

```js
db.runCommand({ connectionStatus: 1 })
```

---

## 八、数据库基础运维操作

### 8.1 查看数据库

```js
show dbs
```

### 8.2 查看集合

```js
use mydb
show collections
```

### 8.3 查看运行状态

```js
db.serverStatus()
```

---

## 九、日志与运行监控

### 9.1 MongoDB 日志

```bash
tail -n 100 /var/log/mongodb/mongod.log
tail -f /var/log/mongodb/mongod.log
```

### 9.2 端口监听

```bash
ss -lntp | grep 27017
```

### 9.3 连接数监控

```bash
mongosh --eval 'db.serverStatus().connections'
```

---

## 十、性能与健康监控（常用）

### 10.1 内存

```bash
mongosh --eval 'db.serverStatus().mem'
```

### 10.2 WiredTiger 缓存

```bash
mongosh --eval 'db.serverStatus().wiredTiger.cache'
```

### 10.3 锁与并发

```bash
mongosh --eval 'db.serverStatus().locks'
```

---

## 十一、磁盘与容量监控

```bash
df -h /data
du -sh /data/mongodb
```

> **生产建议**

* 磁盘使用率 ≥ 80% 预警
* 数据增长趋势需纳入监控

---

## 十二、权限与安全检查

### 12.1 数据目录属主检查（关键）

```bash
stat -c '%U:%G' /data/mongodb
```

必须为：

```text
mongod:mongod
```

### 12.2 常见致命问题

| 问题        | 表现                |
| --------- | ----------------- |
| 数据目录属主错误  | mongod 启动 exit 14 |
| fork=true | systemd 启动失败      |
| 权限混乱      | WiredTiger 无法打开   |

---

## 十三、运维脚本体系（FYP 用户）

### 13.1 脚本目录

```text
/home/FYP/ops/mongodb
```

### 13.2 脚本功能说明

| 脚本                  | 功能          |
| ------------------- | ----------- |
| start.sh            | 启动 MongoDB  |
| stop.sh             | 停止 MongoDB  |
| restart.sh          | 重启 MongoDB  |
| status.sh           | 状态检查        |
| health_check.sh     | 端口 + 连接健康检查 |
| metrics.sh          | 核心指标采集      |
| disk_check.sh       | 磁盘监控        |
| permission_check.sh | 权限巡检        |
| panic_check.sh      | 自动自愈        |

---

## 十四、定时巡检（cron）

```text
* * * * * /home/FYP/ops/mongodb/health_check.sh
*/5 * * * * /home/FYP/ops/mongodb/metrics.sh
*/10 * * * * /home/FYP/ops/mongodb/panic_check.sh
0 3 * * * /home/FYP/ops/mongodb/disk_check.sh
0 3 * * * /home/FYP/ops/mongodb/permission_check.sh
```

---

## 十五、故障排查速查表（高频）

| 现象      | 排查顺序                          |
| ------- | ----------------------------- |
| 无法连接    | systemctl → 端口 → 日志           |
| 启动失败    | journalctl → dbPath 权限        |
| exit 14 | 数据目录属主 / fork 配置              |
| 性能下降    | connections / cache / slowlog |

---

## 十六、运维原则总结（交接重点）

1. **MongoDB 永远不以 root 运行**
2. **systemd + fork=false**
3. **数据目录权限是第一生命线**
4. **运维脚本只做控制，不直接操作数据**
5. **所有路径、端口、二进制集中在 env.sh 管理**

---

## 十七、后续可扩展方向（非当前必需）

* 副本集（Replica Set）
* Prometheus + MongoDB Exporter
* 慢查询分析平台
* 备份（mongodump / filesystem snapshot）

---

### 📌 交付说明

这份文档可直接作为：

* 技术组交接文档
* 新同事上手手册
* 生产环境操作规范

如果你愿意，我可以继续为你：

* 输出 **PDF / Word 版**
* 生成 **运维 SOP 流程图**
* 拆成 **新人培训版 + 高级运维版**
* 编写 **应急故障 Runbook**

你只需要告诉我下一步交付形式即可。
