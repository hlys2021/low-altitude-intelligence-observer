# Runbook 索引

S0 只建立运行手册目录和责任边界。可执行步骤将在对应阶段通过实际演练后补全，未演练内容不得标记为可用。

| 手册 | 形成阶段 | 当前状态 |
|---|---|---|
| staging 部署与启动 | S1 | LOCAL_VERIFIED，STAGING_PENDING |
| 健康检查与故障定位 | S1 | LOCAL_VERIFIED，STAGING_PENDING |
| 备份与恢复 | S1 初版，S7 实演 | LOCAL_RESTORE_VERIFIED，STAGING_PENDING |
| 信源维护 | S2 | NOT_STARTED |
| 刊期补偿与跳过 | S3 | NOT_STARTED |
| 内容审核 | S5 | NOT_STARTED |
| 发布、修订与回滚 | S6 | NOT_STARTED |
| 安全事件与密钥轮换 | S7 | NOT_STARTED |
| 14 天试运行 | S8 | NOT_STARTED |

所有 runbook 必须包含前置条件、命令、预期输出、失败处理、回退方式、责任角色和最近一次演练时间。
