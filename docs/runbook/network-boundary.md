# 网络边界与 HTTPS

## Compose 网络

| 网络 | 服务 | 目的 |
|---|---|---|
| `app` | gateway、web、admin-web、backend、worker、crawler | HTTP 服务互通及 backend/worker/crawler 外部 API 出站 |
| `data`，internal | MongoDB、Redis、Qdrant、backend、worker、crawler | 数据服务隔离，禁止直接公网路由 |

宿主端口规则：

- 仅 gateway 映射 `${GATEWAY_BIND}:${GATEWAY_PORT}:80`。
- 安全默认 `127.0.0.1:8080`。
- staging 若显式设置 `0.0.0.0`，必须先由主机防火墙只开放 80/443，并确保数据库端口未开放。
- 管理端使用独立 Host 路由；建议叠加 VPN、身份代理或 IP allowlist。

## HTTPS 模式

推荐由宿主反向代理、云负载均衡或受控 CDN 终止 TLS，再转发到 `127.0.0.1:${GATEWAY_PORT}`。必须：

- TLS 1.2+；
- 自动续期和到期告警；
- 转发正确的 `Host`、`X-Forwarded-For`、`X-Forwarded-Proto`；
- 用户域名指向 web，管理域名指向 admin-web；
- 不将 backend 或数据库作为 TLS upstream 直接公开。

证书、私钥和 CDN Token 不进入仓库或 Compose 日志。S1 staging 门禁必须记录实际域名、证书颁发者、到期日和外部端口扫描结果。

## 验证

```bash
docker compose --env-file .env config --format json
docker compose --env-file .env ps
ss -lntp
```

结构化 Compose 中除 gateway 外所有服务的 `ports` 必须为空。外部扫描只能发现批准的 Web 端口。
