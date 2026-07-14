# MongoDB 备份与恢复

## 备份

Linux：

```bash
./scripts/backup/backup.sh .env backups
```

Windows：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/backup/backup.ps1 .env backups
```

输出包括 MongoDB gzip archive、脱敏配置包和 SHA-256 文件。运行时 `.env` 不进入配置包。备份目录必须位于仓库工作区内并被 Git 忽略；正式 staging 应在完成后同步到加密、访问受控的异机存储。

## 恢复前检查

1. 校验 SHA-256。
2. 确认目标环境和备份时间。
3. 停止 gateway、web、admin-web、crawler、backend、worker，避免恢复期间写入。
4. 确保 MongoDB 健康、目标磁盘足够。
5. 记录恢复工单和回退点。

## 恢复

Linux：

```bash
./scripts/restore/restore.sh backups/mongodb-YYYYMMDD-HHMMSS.archive.gz .env --confirm
```

Windows：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/restore/restore.ps1 `
  backups/mongodb-YYYYMMDD-HHMMSS.archive.gz .env -ConfirmRestore
```

恢复使用 `mongorestore --drop`，未提供显式确认时拒绝执行。

## 恢复后断言

- MongoDB healthcheck 通过；
- 应用账号可连接，root 密钥未进入日志；
- 管理员、来源、任务和恢复探针与备份时一致；
- 重启全栈后 readiness 四项为 true；
- 记录实际 RPO、RTO、archive 哈希和恢复操作者。

Qdrant 快照或可重建方案在 S7 完成；S1 不把 MongoDB 备份误写为全系统灾备。
