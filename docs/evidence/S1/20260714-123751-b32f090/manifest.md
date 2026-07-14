# S1 门禁证据清单

| 字段 | 值 |
|---|---|
| Stage | S1 |
| Run ID | `20260714-123751-b32f090` |
| 执行日期 | 2026-07-14 |
| 分支 | `feature/s1-staging-deployment` |
| S0 基线 | `b32f090fd59cec55d05a0042333983bbbb45a851` |
| 测试环境 | Windows 10 + Docker Desktop 4.72.0，Linux containers |
| 最终状态 | `BLOCKED` |
| 阻塞项 | 尚无持续 Linux staging 主机、正式域名/DNS/TLS 和异机备份目标 |

## 1. 实现范围

- Compose 分离 `app` 与 internal `data` 网络，只有 gateway 发布宿主端口。
- MongoDB 使用独立应用账号；移除弱默认回退并增加生产启动安全校验。
- 固定 Qdrant `v1.18.0`，与 JS client 1.18 匹配。
- backend 等待健康 worker；worker 健康检查验证 Redis 心跳。
- 9 个服务均配置 healthcheck、日志轮转、内存/CPU/PID 上限和 `no-new-privileges`。
- Nginx 使用 Docker DNS 动态解析，容器重建后不缓存旧 upstream IP。
- 增加 Linux/Windows 部署、停止、回滚、备份和恢复脚本。
- runtime backend/crawler 只安装生产依赖，不携带开发工具链。
- 修复 crawler job status controller 错误注册在无 HTTP listener 的 worker 模块的问题。
- 日志和异常响应对 URL Token、Bearer、JSON-like 密钥字段脱敏。

## 2. 配置与构建

### Preflight

```text
preflight.ps1 .env.example -> exit 1
```

正确拒绝的占位符键包括 MongoDB、JWT、管理员、crawler、Chat API 和 Embedding API 配置。

```text
new-test-env.ps1 .env.s1.test
preflight.ps1 .env.s1.test -> exit 0
```

随机测试密钥未输出，`.env.s1.test` 被 `.gitignore` 排除。

### Compose 结构化断言

`docker compose --env-file .env.s1.test config --format json` 解析成功：

- 9 个服务全部有 healthcheck、日志轮转和资源上限；
- 只有 gateway 有 `ports`，绑定 `127.0.0.1:18080`；
- MongoDB、Redis、Qdrant、backend、worker、crawler 无宿主端口；
- backend 的 worker 依赖条件为 `service_healthy`；
- Qdrant 固定为 `qdrant/qdrant:v1.18.0`，registry manifest 实际存在。

首次构建发现上游 backend lockfile 缺少 `gcp-metadata@5.3.0` 和 `gaxios@5.1.3`，已用 `npm install --package-lock-only --ignore-scripts` 同步。随后四个应用镜像构建通过。

## 3. 自动化测试

在 backend Dockerfile `builder` 阶段运行：

```text
docker run --rm clueark-backend-test:s1 npm test -- --runInBand
```

结果：2 suites、9 tests 全部通过，覆盖生产弱配置拒绝和 URL/异常/stack 脱敏。

脚本语法：

- Git for Windows `sh -n` 检查 7 个 shell 脚本和 Mongo init 脚本，exit 0。
- PowerShell AST parser 检查全部 `.ps1`，无 parse error。
- `git diff --check`，exit 0。

## 4. 实际部署与健康

执行 `scripts/deploy/up.ps1 .env.s1.test`，实际构建、强制重建并等待：

- MongoDB、Redis、Qdrant、worker、backend、web、admin-web、crawler、gateway 全部 healthy；
- gateway 是唯一宿主映射：`127.0.0.1:18080->80/tcp`；
- `GET /api/health/ready` 返回 200，mongo/redis/qdrant/worker 均 `ok: true`；
- 用户端 `http://127.0.0.1:18080` 打开登录页，浏览器无 console error；
- 管理端 `http://admin.localhost:18080` 打开独立登录页，浏览器无 console error；
- 管理员探针返回 HTTP 201、role=admin、tokenPresent=true，未输出凭据或 Token。

首次运行日志发现并修复：

1. Qdrant 1.15 与 client 1.18 兼容警告；升级固定到 1.18.0 后消失。
2. crawler 回写 `/api/internal/jobs/:id/status` 返回 404；controller 注册到 backend 后路由映射成功，404 消失。
3. Nginx 缓存重建前容器 IP 导致 502；改用 Docker DNS 动态解析并强制重建后，完整 API 链稳定返回 200。

## 5. 日志脱敏

恶意请求：

```text
GET /api/not-found?access_token=S1SecretShouldNotAppear
```

结果：

- 响应 `message` 使用 `<redacted>`；
- 响应 `path` 使用 `%3Credacted%3E`；
- ExceptionFilter stack 和 HTTP 日志均只出现脱敏值；
- 限定时间日志中原始字符串出现次数为 0；
- 日志中没有 Qdrant 兼容警告或 internal jobs 404。

## 6. 持久化、备份与恢复

### 重启持久化

1. 写入 `app.s1_persistence_probes`：`before-backup`。
2. 执行标准 `down.ps1`，未使用 `-v`。
3. 执行标准 `up.ps1`，9 服务恢复 healthy。
4. 探针断言：`probe-ok:before-backup`。

### 真实备份恢复

- 生成 `mongodb-20260714-122838.archive.gz`，大小 952,540 bytes。
- 同时生成不含运行时 `.env` 的配置 zip 和 SHA-256 文件。
- 将探针改为 `after-backup` 并确认。
- 停止应用写入服务，执行 `mongorestore --drop`。
- 恢复报告：3,167 documents successful，0 failed。
- 恢复后探针重新为 `probe-ok:before-backup`。
- 标准一键部署重新拉起后 9 服务 healthy，readiness 200。

原始备份位于被 Git 忽略的本地 `backups/`，不进入提交。

## 7. 回滚演练

执行：

```text
rollback.ps1 b32f090fd59c .env.s1.test
```

脚本先检查 backend/crawler/web/admin-web 四个目标镜像存在，再使用 `--no-build --force-recreate --wait` 切换。结果 9 个服务全部 healthy，readiness 200，持久卷未删除。

## 8. 依赖审计残余风险

backend 完整安装报告 49 个漏洞，其中 3 critical 位于开发依赖。runtime 已改为 `npm ci --omit=dev`，生产依赖审计为：0 critical、15 high、9 moderate。crawler runtime 为 4 high、7 moderate。未执行破坏性的 `npm audit fix --force`；需要在 S7 逐项升级、回归并形成安全报告。

## 9. 门禁判定

| S1 强制项 | 本地结果 | 阶段判定 |
|---|---|---|
| 一条命令可部署 | PASS | 已实际多次执行 |
| 关键服务健康 | PASS | 9 服务 healthy，readiness 四项 true |
| 重启后数据保留 | PASS | down/up 探针通过 |
| 公网不暴露数据库 | PASS | Compose 结构与本机映射仅 gateway |
| 默认密码已修改/弱配置拒绝 | PASS | 双层 preflight + 服务启动校验 |
| 日志无密钥 | PASS | 恶意 Token 用例原值 0 次 |
| staging 可访问 | BLOCKED | 缺少持续 staging 主机、域名和 TLS |
| 回滚可执行 | PASS | 本地回滚脚本演练通过 |

由于“staging 可访问”没有实际证据，S1 总状态为 `BLOCKED`，不是 `PASS`。不得进入 R1 或 S2。解除阻塞后必须在 staging 重跑部署、外部端口扫描、HTTPS、登录、队列、重启持久化、异机备份和回滚测试，并生成新的 S1 manifest。
