# Gateway 域名与 TLS

`gateway.conf` 按 Host 将用户域名转发到 `web`，将 `admin.clueark.com` 和本地 `admin.localhost` 转发到 `admin-web`。所有 upstream 使用 Docker DNS 动态解析，允许容器独立重建。

生产环境建议在宿主反向代理、负载均衡或受控 CDN 终止 HTTPS，再转发到仅监听 `127.0.0.1` 的 gateway。若 gateway 直接绑定 `0.0.0.0`，必须由主机防火墙限制入口，且不得发布 MongoDB、Redis、Qdrant、backend 或 crawler 端口。

修改正式域名后必须执行：

```bash
nginx -t
docker compose --env-file .env up -d --force-recreate gateway
curl --fail https://<user-domain>/api/health/ready
curl --fail https://<admin-domain>/
```

证书私钥、DNS Token 和 CDN 凭据不得写入本目录。
