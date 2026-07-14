# 开发前决策登记表

> 状态说明：`OPEN` 待确认，`PROPOSED` 已给出建议，`ACCEPTED` 已批准，`SUPERSEDED` 已被后续决策替代。

## 1. 必须提前明确的事项

| ID | 决策事项 | 建议默认值 | 最迟时间 | 状态 |
|---|---|---|---|---|
| D-001 | 仓库导入方式 | 以当前工作区为目标仓库根目录，导入 ClueArk 完整历史；`origin` 指向 hlys2021 仓库，`upstream` 指向 lqomg/ClueArk | S0 开始前 | ACCEPTED |
| D-002 | 上游基线 | 固定 `2feafc3275050119298d7fc2218adae63bd34ee6`；S0 期间不追随新提交 | S0 开始前 | ACCEPTED |
| D-003 | Git 工作流 | `main` 受保护；每阶段独立分支和 PR；门禁证据随 PR；未经审查不直接合并或打 tag | S0 开始前 | ACCEPTED |
| D-004 | 推送权限与提交身份 | 使用 `hlys2021` / `geryhuang21@gmail.com`，允许按任务书推送阶段分支 | 首次提交前 | ACCEPTED |
| D-005 | staging 环境 | 持续在线 Linux x86_64；初始建议至少 4 vCPU、12 GiB RAM、80 GiB SSD，最终容量由 S1 实测修正 | S1 开始前 | ACCEPTED |
| D-006 | 域名与 TLS | 分离用户端和管理端域名；仅 gateway 暴露 80/443；admin 可再加 VPN/IP allowlist | S1 部署前 | ACCEPTED |
| D-007 | 密钥交付 | 由指定管理员通过 staging secret store 或主机受限 env 文件注入；禁止通过聊天、Git、日志传递 | S1 部署前 | ACCEPTED |
| D-008 | 刊期锚点 | 首个窗口从 `2026-07-14 09:00 Asia/Shanghai` 开始，之后每 72 小时一个窗口；在窗口结束时生成草稿 | S3 开始前 | ACCEPTED |
| D-009 | 调度字段语义 | 将任务书的 `scheduled_publish_*` 解释为自动“生成草稿”时间；公开发布仍只能人工触发 | S3 开始前 | ACCEPTED |
| D-010 | 停机补偿策略 | 默认最多自动补 4 期；更早窗口标记 `SKIPPED` 并记录原因，允许管理员手动补生成 | S3 开始前 | ACCEPTED |
| D-011 | observer 数据所有权 | 复用 MongoDB 服务，但使用独立 `observer` 数据库和最小权限账号；通过内部 API 读取 ClueArk 证据，不读取其内部集合 | S3 设计前 | ACCEPTED |
| D-012 | 审核与发布角色 | 至少区分 `EDITOR`、`REVIEWER`、`PUBLISHER`、`ADMIN`；批准人与发布人原则上分离 | S5 设计前 | ACCEPTED |
| D-013 | LLM 供应商与模型 | 选定一个 OpenAI 兼容 Chat API；必须支持可靠 JSON 输出、超时和成本统计；模型名固定进配置与证据 | S3 接口设计前 | OPEN |
| D-014 | Embedding 供应商与模型 | 选定 OpenAI 兼容 Embedding API，固定模型和向量维度；模型变更需要新集合或重建方案 | S3/S4 前 | OPEN |
| D-015 | LLM/Embedding 预算 | 给出日/月硬上限、单期上限、告警阈值和超限降级规则 | S5 前 | OPEN |
| D-016 | 来源审核责任 | 指定来源合规审核人；确认 robots/terms 复查周期和被拒来源的审批流程 | S2 开始前 | OPEN |
| D-017 | 首批语言范围 | 中文、英文为必选；其他语言允许采集但需保留原文并标记机器翻译状态 | S2 开始前 | ACCEPTED |
| D-018 | 60 个来源分布 | 不强制每期地区平均；初始 catalog 必须六主题都有 A/B 来源，采购主题必须含原始公告平台 | S2 开始前 | ACCEPTED |
| D-019 | 内容保存与版权 | 默认保存抽取文本、哈希和必要快照用于审计，不公开再分发全文；明确原文保留期限 | S2 前 | OPEN |
| D-020 | 试运行通过阈值 | 在采集真实基线后冻结来源成功率、重复率、采购字段完整率和人工事实修改率阈值，不能到 S8 再临时定义 | S2 门禁前 | OPEN |
| D-021 | 备份目标 | 明确加密备份位置、保留周期、责任人；RPO 24h、RTO 4h | S7 前 | ACCEPTED |
| D-022 | 告警通道 | 指定内部邮件、Webhook 或其他通道及值班接收人；真实外部发布适配器仍默认关闭 | S7 前 | OPEN |
| D-023 | 14 天运行起点 | 只有 S7 PASS 且 staging 配置冻结后才能开始计时；中断是否重计按故障严重度写入试运行方案 | S8 前 | ACCEPTED |
| D-024 | 独立审查人 | R1-R4 使用未实施对应代码的独立审查者/Agent，最终发布批准人另行指定 | R1 前 | OPEN |

## 2. 建议直接接受的技术口径

以下口径来自任务书和上游实际结构，建议作为默认批准项：

- 使用当前工作区作为目标仓库根目录，保留完整上游历史和 MIT License。
- 基线固定到已核查 SHA，不在阶段中途无审查更新 upstream。
- 保持上游 `npm`/`package-lock.json`，不迁移到 pnpm workspace。
- `observer-publisher` 独立服务、独立数据所有权，通过鉴权只读 API 获取 ClueArk 候选证据。
- 数据库、Redis、Qdrant 只在 Compose 内网可达；公网仅暴露 gateway。
- 自动任务只生成草稿，任何超时、补偿、降级都不能自动发布。
- S7 通过后才开始 S8 的 14 天计时。

## 3. 需要项目方提供的外部输入

1. 目标 GitHub 仓库写权限、提交身份和 PR 审批人。
2. staging 主机登录方式、域名/DNS/TLS 管理方式和可用备份存储。
3. LLM 与 Embedding 的供应商、模型、测试密钥交付渠道和预算。
4. 来源合规审核人、内容审核人、发布人和最终验收人。
5. 告警接收通道以及 RPO/RTO、数据保留期的业务批准值。

## 4. 确认方式

项目方可回复“接受所有建议默认值”，再逐项补充 `OPEN` 项；也可直接按 ID 修改。例如：

```text
D-001/D-002/D-003：接受
D-004：提交身份为 <name>/<email>，由 <role> 审批
D-005：staging 为 <host/spec>
D-008：改为 <anchor>
D-013/D-014：供应商与模型为 <...>
```

决策一旦 `ACCEPTED`，后续变更必须记录原因、批准人、时间和受影响阶段；已通过阶段若受影响，必须重跑门禁。
