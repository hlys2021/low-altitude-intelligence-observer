# S0 项目基线

## 基线标识

| 项目 | 值 |
|---|---|
| 基础项目 | ClueArk |
| 上游仓库 | `https://github.com/lqomg/ClueArk.git` |
| 上游分支 | `main` |
| 固定 commit | `2feafc3275050119298d7fc2218adae63bd34ee6` |
| 上游历史 | 完整，非 shallow；基线核查时 84 个提交 |
| License | MIT，保留根目录 `LICENSE` 和 ClueArk contributors 版权信息 |
| 目标仓库 | `git@github.com:hlys2021/low-altitude-intelligence-observer.git` |
| S0 分支 | `chore/s0-project-baseline` |

S0 期间不追随新的 upstream 提交。后续同步必须在独立分支执行，记录同步前后 SHA、冲突和完整回归结果。

## 仓库结构

| 路径 | 基线职责 | 定制策略 |
|---|---|---|
| `frontend/` | React 18 + Vite 用户端 | 只增加刊期浏览和归档入口所需的最小改动 |
| `admin-web/` | React 18 + Ant Design 管理端 | 增加来源治理、刊期审核和发布控制页面 |
| `backend/` | NestJS API、worker、BullMQ、MongoDB/Qdrant 接口 | 仅增加稳定、只读、鉴权的内部证据 API 等必要扩展 |
| `crawler/` | NestJS + Cheerio 网页列表采集 | 复用采集契约，增加合规和来源治理字段所需改动 |
| `data/` | 内置信源目录 | 新增低空行业来源 catalog，保留可审查元数据 |
| `deploy/` | Nginx gateway 配置 | S1 增加 staging、安全边界和 HTTPS 文档 |
| `docker-compose.yml` | 单机 Compose 入口 | S1 增加 `observer-publisher` 并完成安全加固 |
| `observer-publisher/` | 当前不存在 | S3 新增，独立负责三日刊、审核、导出和归档 |
| `docs/` | 项目文档与阶段证据 | 定制文档集中存放，避免污染上游模块 |

## 服务依赖

```text
gateway
  -> web
  -> admin-web

web/admin-web
  -> backend

backend
  -> mongodb
  -> redis
  -> qdrant
  -> worker heartbeat

worker
  -> mongodb
  -> redis
  -> qdrant

crawler
  -> backend

observer-publisher (S3 target)
  -> authenticated ClueArk internal HTTP API
  -> dedicated observer database/user on MongoDB service
  -> redis queue
  -> configured Chat API
```

## 关键环境要求

- Docker Engine 与 Docker Compose；生产目标为 Linux containers。
- 本地 Node 20+；上游 Dockerfile 使用 Node 22。
- 子项目使用 `npm ci` 和各自的 `package-lock.json`，不使用 pnpm workspace。
- MongoDB 7、Redis 7、Qdrant、Nginx 1.27-alpine。
- 必需敏感配置通过运行环境注入，不进入 Git。
- DeepSeek 兼容 Chat API 和 OpenAI 兼容 Embedding API 的最终供应商、模型与预算在后续阶段决策。

## 上游基线风险

这些风险在 S0 记录但不在 S0 越阶段修复：

1. MongoDB 和 Qdrant 默认发布到 `0.0.0.0`；S1 必须取消公网暴露。
2. MongoDB Compose 默认值包含弱口令回退，应用复用 root 账号；S1 必须增加启动前强密钥检查和最小权限账号。
3. Qdrant 使用 `latest`；S1 必须固定经验证镜像版本。
4. worker 的 Compose healthcheck 被禁用；S1 必须提供可验证的真实就绪和依赖关系。
5. backend Dockerfile 以 root 运行；S7 评估并收敛运行权限。
6. Dockerfile 构建设置 3072 MiB Node heap；当前 Docker 总配额约 7.67 GiB，需要在 S1 记录全栈峰值。

## S0 变更边界

本阶段只增加基线、ADR、runbook 索引、准备记录和门禁证据，不修改业务代码，不修复 S1-S8 功能。
