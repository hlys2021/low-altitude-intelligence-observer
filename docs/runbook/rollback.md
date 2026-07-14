# 应用版本回滚

每次部署使用 Git short SHA 作为四个自建镜像的 `RELEASE_VERSION`。回滚不修改数据库结构，不拉取未知镜像，只允许切换到本机/主机上已存在且已验证的镜像标签。

## 前置检查

1. 目标 release 的 backend、crawler、web、admin-web 镜像均存在。
2. 目标版本与当前数据库 schema 兼容。
3. 必要时先执行 MongoDB 备份。
4. 记录当前 release 和回滚原因。

## 执行

Linux：

```bash
./scripts/deploy/rollback.sh <release-version> .env
```

Windows：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/deploy/rollback.ps1 `
  <release-version> .env
```

脚本先检查强配置和全部目标镜像，再用 `--no-build --force-recreate --wait` 切换；缺少任一镜像立即失败。

## 验证

- 9 个服务均 healthy；
- readiness 四项为 true；
- 用户端和管理端可访问；
- 登录、创建监控和队列消费通过；
- `docker compose images` 显示目标 release；
- 数据未丢失。

若回滚失败，保持故障现场和日志，恢复到回滚前镜像或按备份恢复手册处理，禁止使用 `docker compose down -v`。
