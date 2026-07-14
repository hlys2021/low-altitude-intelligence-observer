# Staging 部署与健康检查

## 前置条件

- Linux x86_64，建议至少 4 vCPU、12 GiB RAM、80 GiB SSD。
- Docker Engine、Docker Compose v2+、Git、受控 DNS/TLS 入口。
- 只有 gateway 可被防火墙放行；MongoDB、Redis、Qdrant、backend、worker、crawler 不开放宿主端口。
- 将 `.env.example` 复制为权限 600 的 `.env`，替换全部 `replace_with_*`，通过受控渠道注入真实 API key。
- 新 MongoDB 数据卷首次启动时会创建独立 `clueark_app` 账号；已有卷不会自动重跑初始化脚本。

## 一条命令部署

Linux：

```bash
./scripts/deploy/up.sh .env
```

Windows 本地验证：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/deploy/up.ps1 .env
```

脚本依次执行：强配置 preflight、`docker compose config`、四个应用镜像构建、全服务强制重建、等待全部 healthcheck、输出 `compose ps`。任何步骤非零退出即部署失败。

## 安全配置检查

preflight 会拒绝：

- 缺失值和 `replace_with_*`、`change_me`、`your_*` 等占位符；
- JWT、管理员密码、MongoDB 密码、crawler 密钥长度不足；
- MongoDB 应用账号复用 root 用户或密码；
- crawler 上报密钥与手工触发密钥相同；
- 无效管理员邮箱；
- Compose 无法解析。

backend/worker 在 `NODE_ENV=production` 时还会执行同等服务内校验，绕过部署脚本也不能用弱配置启动。

## 健康检查

```bash
docker compose --env-file .env ps
curl --noproxy '*' --fail http://127.0.0.1:${GATEWAY_PORT}/api/health/ready
```

readiness 必须同时返回：

```json
{
  "mongo": {"ok": true},
  "redis": {"ok": true},
  "qdrant": {"ok": true},
  "worker": {"ok": true}
}
```

gateway healthcheck 请求完整 API 代理链。web/admin/crawler 检查自身 HTTP，backend 检查四个依赖，worker 检查 Redis 心跳键。

## 访问验证

1. 用户入口能打开登录页。
2. 管理入口使用独立域名；本地可用 `http://admin.localhost:<port>`。
3. 使用种子管理员登录管理端。
4. 创建或启用测试信源，确认 worker 消费和 crawler 状态回写没有 404。
5. 日志中不得出现密码、Cookie、Authorization 或查询参数 Token。

Nginx 使用 Docker DNS 动态解析 upstream，backend/web/admin 容器重建后不应因缓存旧 IP 返回 502。

## 停止与重启

```bash
./scripts/deploy/down.sh .env
./scripts/deploy/up.sh .env
```

`down` 不带 `-v`，不得删除持久卷。重启后应复核管理员、来源、任务和测试探针仍存在。

## 失败处理

```bash
docker compose --env-file .env ps
docker compose --env-file .env logs --tail 200 backend worker crawler gateway
```

- 基础服务不健康：先查 MongoDB/Redis/Qdrant healthcheck。
- worker 不健康：查生产配置校验、Redis 和 Qdrant 日志。
- backend 不健康：确认 worker 心跳和应用账号认证。
- gateway 502：分别从 gateway 请求 web、从 web 请求 backend，并检查 Docker DNS。
- 构建失败：保留完整构建日志，禁止改用 `npm install` 绕过 lockfile。
