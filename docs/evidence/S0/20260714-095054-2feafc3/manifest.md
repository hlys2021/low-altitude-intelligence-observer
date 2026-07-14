# S0 门禁证据清单

| 字段 | 值 |
|---|---|
| Stage | S0 |
| Run ID | `20260714-095054-2feafc3` |
| 执行日期 | 2026-07-14 |
| 分支 | `chore/s0-project-baseline` |
| 基线 HEAD | `2feafc3275050119298d7fc2218adae63bd34ee6` |
| 上游 | `https://github.com/lqomg/ClueArk.git` |
| 目标仓库 | `git@github.com:hlys2021/low-altitude-intelligence-observer.git` |
| 最终状态 | `PASS` |

## 1. 仓库与上游

执行：

```text
git remote -v
git rev-parse HEAD
git rev-parse --is-shallow-repository
git rev-list --count upstream/main
git fsck --no-dangling
```

结果：

- `origin` fetch/push 均为 `git@github.com:hlys2021/low-altitude-intelligence-observer.git`。
- `upstream` fetch/push 均为 `https://github.com/lqomg/ClueArk.git`。
- HEAD 与 `upstream/main` 均为 `2feafc3275050119298d7fc2218adae63bd34ee6`。
- 仓库不是 shallow；上游基线包含 84 个提交。
- `git fsck --no-dangling` 退出码为 0，无错误输出。

## 2. License 与基线文件

执行：

```text
git diff --exit-code upstream/main -- LICENSE docker-compose.yml .env.example
Get-FileHash -Algorithm SHA256 LICENSE,.env.example,docker-compose.yml
```

结果：

- 上述三个上游文件没有差异。
- `LICENSE` SHA-256：`2328810CC8F2D500C5BA277A4ADE74CCDA272D8ECC3F562D0AEC23C3C14EC026`
- `.env.example` SHA-256：`6C630807F358039F90CB59DE96D0C3F825C76488A0B9EBBA4641C50165CEE5C8`
- `docker-compose.yml` SHA-256：`49EF3B6CD626149997F2A82BCF62525C4AC43A8581EFB2264F5A24D2B613C61C`
- `LICENSE` 为 MIT License，保留 `Copyright (c) 2026 ClueArk contributors`。
- `docs/baseline`、`docs/adr`、`docs/runbook`、`.env.example` 和架构图均存在。

## 3. 环境检查

实际检查结果：

- Git 2.45.2.windows.1。
- Docker Desktop 4.72.0，Engine 29.4.2，linux/amd64。
- Docker Compose 5.1.3。
- Docker 配额为 6 CPU、8,235,642,880 bytes 内存。
- Node 20.18.0；pnpm 10.34.5，但项目按上游使用 npm lockfile。
- 主机约 15.83 GiB 内存；C: 可用约 77.43 GiB。
- 计划端口中宿主机 6379 已由现有 Redis 占用；Compose Redis 不发布宿主端口，不构成本阶段解析冲突。

完整记录：`docs/baseline/environment-2026-07-14.md`。

## 4. Compose 解析

使用 `.env.example` 的占位符临时复制为被 Git 忽略的 `.env`，执行后立即删除：

```text
docker compose config --quiet
docker compose config --services
docker compose config --images
```

三条命令退出码均为 0。解析服务：

```text
mongodb
qdrant
redis
worker
backend
admin-web
crawler
web
gateway
```

临时 `.env` 删除后经 `Test-Path .env` 验证为 `False`。

## 5. 敏感信息检查

执行常见凭据格式扫描：

```text
rg -n --hidden -g !.git/** -g !assets/** "(sk-[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----)" .
```

结果：无匹配。人工复核敏感字段赋值时只发现：

- `.env.example` 中的 `replace_with_*` 占位符；
- Compose 中已记录为 S1 风险的 `change_me_root_password` 弱默认回退；
- 示例注释中的 Header 名称。

未发现真实 API key、Token、Cookie、密码或私钥。`gitleaks` 未安装，因此本次采用确定性格式扫描和敏感字段人工复核；后续 CI 应增加专用 secret scanner。

## 6. 阶段边界与已知风险

S0 未修改业务代码、Compose 或上游环境变量模板。以下内容已记录但属于 S1/S7：

- MongoDB/Qdrant 的宿主端口暴露；
- MongoDB 弱默认值和 root 应用账号；
- Qdrant `latest` 标签；
- worker 缺少 Compose healthcheck；
- backend 容器以 root 运行。

## 7. 门禁判定

| 强制项 | 结果 | 证据 |
|---|---|---|
| upstream 正确 | PASS | remote、HEAD、完整历史与 fsck |
| License 保留 | PASS | 无差异检查与 SHA-256 |
| 基线文档完整 | PASS | baseline、ADR、runbook、架构和环境记录 |
| 无真实密钥 | PASS | 格式扫描、字段复核、无 `.env` |
| Compose 可解析 | PASS | 三条 Compose config 命令退出码 0 |
| Git 工作区干净 | PASS | 提交后 `git status --porcelain --untracked-files=all` 无状态项 |

提交后检查同时确认：提交父节点为固定上游 SHA，作者为 `hlys2021 <geryhuang21@gmail.com>`，`git diff HEAD^ HEAD --check` 退出码为 0，且项目根目录不存在 `.env`。S0 六项强制门禁全部通过。
