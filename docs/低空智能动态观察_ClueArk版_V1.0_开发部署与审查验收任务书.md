# 低空智能动态观察（ClueArk 版）V1.0
## 开发、部署、审查与验收工作任务书

> 文档状态：可执行版
> 编制日期：2026-07-13
> 适用对象：开发 Agent、审查 Agent、测试人员、内容运营人员、系统管理员
> 基础项目：ClueArk（MIT License）
> 上游仓库：`https://github.com/lqomg/ClueArk`
> 建议项目仓库：`git@github.com:hlys2021/low-altitude-intelligence-observer.git`

---

## 1. 项目目标

基于 ClueArk 建设“低空智能动态观察”系统，持续采集、归并、研判全球范围内与以下主题有关的公开信息：

1. 低空经济；
2. 无人机与无人系统；
3. 人工智能、具身智能、自主系统和边缘智能；
4. 卫星互联网、卫星物联网及天地一体化通信；
5. 行业政策、监管规则、标准规范；
6. 政府采购、企业采购、招标公告、中标结果和合作机会。

系统每三天形成一期《低空智能动态观察》，默认以 `Asia/Shanghai` 为业务时区，按连续、不重叠的 72 小时窗口生成。系统必须完成从“信息采集—去重聚类—证据分级—主题研判—内容草稿—人工复核—发布归档”的完整闭环。

本项目第一阶段的核心目标不是追求资讯数量，而是形成：

- 可追溯的信息来源；
- 稳定的三日刊节奏；
- 少而准的行业信号；
- 可人工复核的研判结果；
- 可持续维护的数据源体系；
- 面向决策、业务拓展和项目机会发现的情报产品。

---

## 2. 总体实施原则

1. **ClueArk 核心最小改动**：优先通过独立模块、独立服务和稳定 API 完成功能，不侵入式改写 ClueArk 的监控、向量检索和采集核心。
2. **上游可同步**：项目仓库必须保留 `upstream` 远程仓库，所有定制改动集中在明确目录和命名空间中。
3. **证据先于结论**：所有关键判断必须指向至少一个有效证据条目。LLM 不得凭空补充政策、公司、金额、时间、采购需求或技术结论。
4. **LLM 只生成结构化结果**：LLM 输出必须先通过 JSON Schema 校验，再由模板渲染为 Markdown、HTML 或其他发布格式。
5. **自动生成、人工发布**：V1.0 只允许自动形成草稿，不允许绕过人工审核自动公开发布。
6. **不硬凑数量**：信息不足时允许缩短篇幅、降低栏目数量或标记“本期有效信号不足”。
7. **全球覆盖但不强行平均**：系统应监控全球信息，但不强制每期覆盖所有地区。
8. **公开信息合规采集**：必须遵守网站服务条款、robots.txt、访问频率限制和相关法律法规。
9. **密钥隔离**：真实密钥不得提交 Git，不得写入 Agent 提示词、日志、截图和测试数据。

---

## 3. 项目边界

### 3.1 V1.0 必须完成

- ClueArk 私有化部署；
- RSS、公开网页列表、公开 JSON API 等信源接入；
- 六大主题监控；
- 全球区域标签；
- 数据去重与事件聚类；
- 证据等级与来源质量管理；
- 连续 72 小时刊期管理；
- 每三天自动生成一期草稿；
- Markdown、HTML、JSON 三种交付格式；
- 后台人工审核、退回、批准和归档；
- 基础检索、刊期浏览和来源追踪；
- 失败重试、任务审计、运行监控和备份；
- 测试、部署、回滚和运维文档。

### 3.2 V1.0 明确不做

- 不自动向公众号、新闻网站或社交媒体直接发布；
- 不建设付费订阅系统；
- 不建设完整 CRM；
- 不采集私域、聊天群、封闭数据库或需绕过权限的数据；
- 不将社交媒体传闻直接作为事实；
- 不用无法解释的“置信度百分比”替代证据质量判断；
- 不自动向招标方发送邮件或提交投标文件；
- 不大规模重写 ClueArk 核心架构；
- 不在本阶段建设移动端 App。

---

## 4. 总体架构

### 4.1 基础能力复用

ClueArk 当前基础能力包括 React + TypeScript 用户端、React + Ant Design 管理端、NestJS 后端、MongoDB、Redis + BullMQ、Qdrant、RSS/网页/JSON API 信源、独立 crawler、监控主题、事件匹配、聚类、通知和 Brief，以及 Docker Compose 部署。

### 4.2 定制架构

```text
ClueArk
├─ frontend
├─ admin-web
├─ backend
├─ worker
├─ crawler
├─ mongodb
├─ redis
├─ qdrant
└─ observer-publisher        # 新增：三日刊编排、审核、导出和发布归档
```

`observer-publisher` 负责：

- 计算连续 72 小时刊期；
- 从 ClueArk 获取候选证据；
- 执行二次质量过滤；
- 组织六大主题和区域信息；
- 调用 LLM 生成结构化稿件；
- 校验证据引用；
- 渲染 Markdown、HTML 和 JSON；
- 管理人工审核状态；
- 保存刊期快照和审计记录；
- 提供发布导出接口。

### 4.3 接口原则

1. 优先使用 ClueArk 已有 HTTP API；
2. 若现有 API 无法提供必要证据，新增最小化、只读、鉴权的内部接口；
3. 禁止 `observer-publisher` 直接依赖 MongoDB 内部集合结构；
4. 禁止绕过 Qdrant 在 HTTP 请求中进行全量余弦计算；
5. 所有跨服务请求必须有超时、重试和幂等键；
6. 内部接口使用服务密钥，密钥仅通过环境变量注入。

---

## 5. 三日刊业务规则

### 5.1 刊期窗口

默认配置：

```yaml
business_timezone: Asia/Shanghai
issue_interval_hours: 72
scheduled_publish_hour: 9
scheduled_publish_minute: 0
```

每期采用连续半开区间：

```text
[window_start, window_end)
```

必须满足：

- 前一期 `window_end` 等于后一期 `window_start`；
- 不重叠；
- 不漏窗；
- 任务失败重试时仍使用原窗口；
- 相同窗口不得生成两个正式刊期；
- 系统停机恢复时按配置补生成漏期或标记缺期；
- 所有底层时间以 UTC 存储，界面按业务时区显示。

### 5.2 刊期状态

```text
PLANNED
COLLECTING
READY
GENERATING
DRAFT
REVIEW_REQUIRED
CHANGES_REQUESTED
APPROVED
PUBLISHED
FAILED
SKIPPED
```

禁止：

- `DRAFT` 直接跳到 `PUBLISHED`；
- `FAILED` 被覆盖而不保留错误记录；
- 已发布刊期被无痕修改；
- 同一刊期存在多个已发布版本。

已发布内容修改时，必须产生修订版本，并保留变更说明。

---

## 6. 主题、地区与标签体系

### 6.1 一级主题

```yaml
themes:
  - low_altitude_economy
  - unmanned_aircraft_systems
  - artificial_intelligence_autonomy
  - satellite_internet_connectivity
  - policy_regulation_standards
  - procurement_tenders
```

### 6.2 二级标签

- 技术研发；
- 产品发布；
- 产业投资；
- 融资并购；
- 场景应用；
- 农林牧业；
- 能源巡检；
- 船舶与港口；
- 公共安全；
- 物流运输；
- 城市治理；
- 空域管理；
- 适航与安全；
- 通信链路；
- 边缘计算；
- 多模态模型；
- 采购需求；
- 招标公告；
- 中标结果；
- 合作征集；
- 科研项目；
- 标准发布。

### 6.3 区域标签

```yaml
regions:
  - china
  - asia_pacific
  - europe
  - north_america
  - middle_east_africa
  - latin_america
  - global
```

不得根据网站域名直接推断事件发生地。区域判定必须综合发布机构所在地、项目实施地、政策适用地、采购交付地和正文明确地点。

---

## 7. 来源与证据等级

### 7.1 证据等级

- **A 级**：政府、监管机构、国际组织、招标采购原始平台、企业官方公告、标准组织、论文原文、法定披露文件。
- **B 级**：主流媒体、专业行业媒体、权威研究机构、专业协会和咨询机构。
- **C 级**：社交媒体、博客、论坛、聚合转载、自媒体。

### 7.2 使用规则

1. 核心事实优先使用 A 级证据；
2. B 级来源可补充背景，重要政策、金额、日期、采购条件应回溯原始来源；
3. C 级来源只能作为线索，不得单独支持关键结论；
4. 无法取得原始证据时，必须明确标注“尚未完成原始来源核验”；
5. 同一事件的多篇转载不得计为多个独立证据；
6. 招标采购信息必须尽量保存原公告链接、公告编号、截止时间和采购主体。

### 7.3 来源注册表字段

```yaml
source_id:
name:
source_type: rss | web | hot_api
publisher_type: government | regulator | company | media | association | research | procurement | community
evidence_grade: A | B | C
country_or_region:
languages:
topics:
url:
crawl_list_url:
poll_interval_sec:
robots_checked_at:
terms_checked_at:
enabled:
review_status: pending | approved | rejected
last_success_at:
last_failure_at:
failure_count:
notes:
```

---

## 8. 三日刊内容结构

每期原则上包括：

1. **本期摘要**：100—180 字，概括真正重要的变化；
2. **关键行业信号**：弹性输出 2—4 条，每条包含事实、重要性、可能影响、证据编号；
3. **主题观察**：六大主题按有效信息输出，信息不足可省略；
4. **全球区域动态**：按实际覆盖输出；
5. **采购与合作机会**：项目名、主体、地区、公告日期、截止时间、采购内容、资格要求、原始链接、风险提示；
6. **对业务的启示**：只提出有证据支撑的产品、贸易、合作、政策或研发启示；
7. **风险与待核实事项**；
8. **来源清单**。

### 8.1 禁止内容

- 无证据的“行业即将爆发”；
- 凭单一来源预测政策确定出台；
- 把企业宣传稿当作独立技术验证；
- 把采购预算等同于最终成交金额；
- 把“拟、计划、测试、试点”写成“已完成、已商用”；
- 伪造引用、日期、数字、机构或项目名称；
- 以虚构置信度数字包装判断。

---

## 9. 数据模型要求

### 9.1 `observation_issues`

```json
{
  "issueId": "LAO-2026-001",
  "issueNo": 1,
  "timezone": "Asia/Shanghai",
  "windowStart": "2026-07-14T01:00:00Z",
  "windowEnd": "2026-07-17T01:00:00Z",
  "status": "DRAFT",
  "generationVersion": "v1",
  "promptVersion": "tri-daily-v1",
  "sourceStats": {},
  "themeStats": {},
  "regionStats": {},
  "evidenceGradeStats": {},
  "contentJson": {},
  "markdownPath": "",
  "htmlPath": "",
  "reviewer": "",
  "reviewNotes": [],
  "approvedAt": null,
  "publishedAt": null,
  "createdAt": "",
  "updatedAt": ""
}
```

### 9.2 `issue_evidence`

至少包含 `evidenceId`、`issueId`、`feedItemId`、`eventClusterId`、`sourceId`、`title`、`canonicalUrl`、`publishedAt`、`capturedAt`、`language`、`themeTags`、`regionTags`、`evidenceGrade`、`contentHash`、`isPrimarySource`、`verificationStatus`、`riskFlags`。

### 9.3 `review_actions`

必须记录操作人、操作时间、原状态、新状态、修改字段、审核意见、是否影响事实、是否触发重新生成。

---

## 10. LLM 生成约束

### 10.1 输入要求

只允许向 LLM 提供：

- 已过滤的证据；
- 明确刊期；
- 主题和地区标签；
- 证据等级；
- 输出 JSON Schema；
- 写作规则；
- 风险措辞规则。

### 10.2 输出结构

```json
{
  "issueTitle": "",
  "period": {"start": "", "end": "", "timezone": ""},
  "summary": "",
  "signals": [
    {
      "title": "",
      "fact": "",
      "importance": "",
      "implication": "",
      "evidenceIds": []
    }
  ],
  "themeSections": [],
  "regionalSections": [],
  "procurementOpportunities": [],
  "businessImplications": [],
  "risksAndOpenQuestions": [],
  "coverageNotice": ""
}
```

### 10.3 校验要求

- 所有 `evidenceIds` 必须存在；
- 关键数字必须能在证据中定位；
- 机构、项目、日期和地区不得脱离证据；
- JSON Schema 校验失败时允许重试一次；
- 第二次失败后进入模板降级；
- 禁止用 LLM 判断链接是否真实；
- 禁止 LLM 自动将 C 级证据升级；
- 禁止 LLM 修改刊期窗口。

---

## 11. 分阶段开发任务

# S0：仓库、许可、基线与实施环境

## 开发任务

1. 创建项目仓库并克隆 ClueArk；
2. 保留 MIT License 和原作者信息；
3. 配置 `origin` 和 `upstream`；
4. 建立 `docs/baseline/`、`docs/adr/`、`docs/runbook/`；
5. 记录上游 commit SHA；
6. 完成 Docker、Node、内存、磁盘、端口检查；
7. 生成基础架构图；
8. 建立 `.env.example`；
9. 形成 ADR-001《ClueArk 定制方式》。

## 开发 Agent 提示词

```text
你是本项目开发 Agent。只执行 S0，不进入业务功能开发。

目标：
1. 以 lqomg/ClueArk 为 upstream；
2. 建立 hlys2021/low-altitude-intelligence-observer 项目基线；
3. 保留 MIT License、版权信息和 upstream remote；
4. 记录上游 SHA、目录结构、服务依赖和环境要求；
5. 创建 ADR-001，采用独立 observer-publisher 扩展；
6. 检查敏感信息和默认密码风险。

Git：
git status
git remote -v
git checkout -b chore/s0-project-baseline
git add LICENSE README* AGENTS.md docs .env.example docker-compose.yml
git diff --cached
git commit -m "chore(baseline): initialize ClueArk observer project"
git push -u origin chore/s0-project-baseline

输出文件变更、上游 SHA、环境检查、风险、测试结果和 Git 状态。
禁止提交真实 .env、删除许可证、大范围格式化或直接合并 main。
```

## 验收门禁

- upstream 正确；
- License 保留；
- 基线文档完整；
- 无真实密钥；
- Compose 可解析；
- Git 工作区干净。

---

# S1：基础部署、网络、安全与可观测性

## 开发任务

- 完善 Docker Compose；
- 配置 MongoDB、Redis、Qdrant、backend、worker、crawler、web、admin-web；
- 新增健康检查；
- 增加反向代理和 HTTPS 说明；
- 数据库和向量服务不得暴露公网；
- 建立日志轮转、资源限制、备份脚本；
- 部署 staging；
- 记录启动、重启和恢复过程。

## 开发 Agent 提示词

```text
执行 S1，分支 feature/s1-staging-deployment。

必须：
- 不破坏 upstream Compose；
- 为关键服务增加 healthcheck；
- backend 等待 worker 心跳和基础服务；
- 数据库与向量服务不直接暴露公网；
- admin 使用独立入口；
- 创建 scripts/deploy、scripts/backup、scripts/restore；
- 创建部署和网络边界文档；
- 对默认密码、空密钥和弱密钥进行启动前检查。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s1-staging-deployment
git add docker-compose.yml deploy scripts docs .env.example
git diff --cached
git commit -m "feat(deploy): add secure staging deployment"
git push -u origin feature/s1-staging-deployment

测试：docker compose config、up、ps、健康检查、登录、创建监控、队列消费、重启恢复。
不得伪造测试结果。
```

## 验收门禁

- 一条命令可部署；
- 关键服务健康；
- 重启后数据保留；
- 公网不暴露数据库；
- 默认密码已修改；
- 日志无密钥；
- staging 可访问；
- 回滚可执行。

---

# S2：信源注册表、主题体系与全球采集

## 开发任务

- 建立六大主题、二级标签和地区标签；
- 建立 A/B/C 证据等级；
- 支持语言、地区、来源禁用、失败次数和最近成功时间；
- 配置合理轮询；
- 建立重复来源和转载识别；
- 建立至少 60 个经审核的初始来源，其中 A 级不少于 30 个；
- 六大主题均有覆盖；
- 采购招标来源包含原始公告平台；
- 形成《信源维护手册》。

## 开发 Agent 提示词

```text
执行 S2，分支 feature/s2-global-source-registry。

每个来源必须填写 publisher_type、evidence_grade、地区、语言、主题、轮询频率和合规检查时间。
建立启用前人工审核、失败自动降频和告警。
转载站不得标 A，社交媒体默认 C，招标信息尽量回溯原公告。
创建 data/low-altitude-source-catalog.json、source-governance.md、initial-source-review.csv。
编写标签映射、来源校验和重复检测测试。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s2-global-source-registry
git add data backend crawler admin-web docs tests
git diff --cached
git commit -m "feat(sources): add global low-altitude source registry"
git push -u origin feature/s2-global-source-registry

完成后输出各主题、地区、语言、证据等级统计，不允许只给总数。
```

## 验收门禁

- 初始来源达到要求；
- 所有来源可追溯；
- A/B/C 判断合理；
- 无绕过访问控制行为；
- 失败来源可观察；
- 后台可维护。

---

# S3：三日刊窗口、幂等调度与数据模型

## 开发任务

- 新增 `observer-publisher`；
- 实现刊期窗口、状态机、幂等键、补生成和跳过；
- 实现候选证据快照；
- 实现主题、地区、等级统计；
- 建立任务失败重试和审计；
- 建立后台刊期列表；
- 单元测试覆盖跨月、跨年、并发、停机恢复。

## 开发 Agent 提示词

```text
执行 S3，分支 feature/s3-tridaily-issue-engine。

强约束：
- 默认 Asia/Shanghai，内部 UTC；
- 窗口连续 [start,end)；
- 相同窗口只能一个刊期；
- 重试不得改变窗口；
- 生成任务幂等；
- 不允许自动发布；
- 使用独立 observer-publisher；
- 不直接读取 ClueArk Mongo 集合；
- 新增内部 API 必须只读、鉴权、分页、限流；
- 记录 promptVersion、generationVersion 和证据快照。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s3-tridaily-issue-engine
git add observer-publisher backend admin-web docker-compose.yml docs tests
git diff --cached
git commit -m "feat(issue): add idempotent 72-hour issue engine"
git push -u origin feature/s3-tridaily-issue-engine

必须运行连续 5 个窗口、并发触发、停机补偿和数据不足测试。
```

## 验收门禁

- 连续 5 期无重叠、无漏窗；
- 并发只生成一份；
- 状态机无非法跳转；
- 错误可追踪；
- 证据快照不可被覆盖。

---

# S4：证据筛选、聚类与质量门禁

## 开发任务

- 复用 Qdrant 匹配和事件聚类；
- 增加时间窗口、来源等级和原始来源过滤；
- 增加采购字段抽取、冲突检测和低质量来源降权；
- 建立候选证据上限和主题平衡；
- 后台可查看入选与淘汰原因；
- 所有规则可配置、可测试。

## 开发 Agent 提示词

```text
执行 S4，分支 feature/s4-evidence-quality-pipeline。

要求：
- 不在 HTTP 读取路径计算全量余弦；
- 保存入选/淘汰原因；
- 同一事件多篇转载最多保留一条主证据和必要补充；
- 关键政策和采购优先原始来源；
- C 级不得单独形成关键行业信号；
- 采购条目缺截止时间或原公告时标红；
- 不强制每期每个主题都有内容。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s4-evidence-quality-pipeline
git add observer-publisher backend admin-web docs tests
git diff --cached
git commit -m "feat(evidence): add explainable issue quality pipeline"
git push -u origin feature/s4-evidence-quality-pipeline
```

## 验收门禁

- 重复事件明显减少；
- 入选原因可查看；
- 关键判断有 A/B 证据；
- C 级独立信号被阻断；
- 采购字段缺失有提示；
- 数据不足不会硬凑。

---

# S5：结构化生成、模板渲染与人工审核

## 开发任务

- 建立版本化 Prompt 和 JSON Schema；
- 建立结构化生成和证据引用验证；
- 建立 Markdown/HTML 模板；
- 建立后台预览、逐段审核、退回、批准和修订；
- 建立低数据量和 LLM 不可用降级模板；
- 区分事实、判断和业务启示。

## 开发 Agent 提示词

```text
执行 S5，分支 feature/s5-editorial-workflow。

必须：
- LLM 只输出 JSON；
- JSON 必须通过 schema；
- 每个 signal、政策、采购和业务启示引用 evidenceIds；
- 引用不存在时整期不得进入审核；
- 数字、金额、日期和机构名必须校验；
- LLM 失败只重试一次，之后规则降级；
- 后台提供预览、修改、退回、批准；
- DRAFT 不得直接发布；
- 已批准后修改必须重新审核；
- 所有修改保留审计。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s5-editorial-workflow
git add observer-publisher admin-web frontend prompts schemas templates docs tests
git diff --cached
git commit -m "feat(editorial): add evidence-bound issue workflow"
git push -u origin feature/s5-editorial-workflow

测试：正常、非法 JSON、无效证据 ID、数字不一致、信息不足、LLM 超时、退回、批准后修改、手机预览。
```

## 验收门禁

- 无证据稿件无法提交；
- JSON 校验有效；
- 审核流程完整；
- 变更有审计；
- 降级可用；
- 不存在自动公开发布。

---

# S6：导出、归档与发布预留

## 开发任务

- 导出 Markdown、完整 HTML、结构化 JSON；
- 生成稳定刊期 URL；
- 建立归档和修订版本；
- 支持复制到公众号或其他平台；
- 预留邮件、Webhook 和公众号草稿接口；
- 外部适配器默认关闭；
- 正式发布必须人工点击；
- 建立发布日志。

## 开发 Agent 提示词

```text
执行 S6，分支 feature/s6-publish-export。

要求：
- 三种格式内容一致；
- HTML 内嵌必要样式，可独立打开；
- 发布动作必须由 APPROVED 发起；
- 外部适配器默认 disabled；
- 测试不得向真实渠道发送；
- 失败时记录错误并允许重试；
- 已发布版本不可无痕覆盖；
- 建立 publishing.md。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s6-publish-export
git add observer-publisher frontend admin-web templates docs tests
git diff --cached
git commit -m "feat(publish): add reviewed issue export and archive"
git push -u origin feature/s6-publish-export
```

## 验收门禁

- 三种格式一致；
- 来源链接可用；
- 归档可检索；
- 修订版有标识；
- 真实外发默认关闭；
- 发布失败可恢复。

---

# S7：安全、备份、监控与恢复

## 开发任务

- URL 校验和 SSRF 防护；
- 管理端权限；
- 服务密钥轮换和日志脱敏；
- 队列积压、来源失败、成本和资源监控；
- MongoDB 备份；
- 配置备份；
- Qdrant 快照或可重建方案；
- 恢复演练；
- 发布前安全检查。

## 开发 Agent 提示词

```text
执行 S7，分支 feature/s7-operations-hardening。

重点：
- 外部 URL 不得访问内网、localhost、file://、私网 IP 或云元数据地址；
- 日志不输出 Token、Cookie、密码和完整敏感正文；
- 管理权限不可越权；
- 队列失败不得无限重试；
- LLM/Embedding 调用有预算上限；
- 数据库不暴露公网；
- 完成一次真实恢复演练。

Git：
git checkout main
git pull --ff-only
git checkout -b feature/s7-operations-hardening
git add backend crawler observer-publisher deploy scripts docs tests
git diff --cached
git commit -m "feat(ops): harden security backup and monitoring"
git push -u origin feature/s7-operations-hardening
```

## 验收门禁

- SSRF、权限、密钥检查通过；
- 备份可恢复；
- 队列积压可发现；
- 成本可统计；
- 关键故障有告警；
- 恢复文档可执行。

---

# S8：14 天试运行与正式交付

## 开发任务

- 连续运行不少于 14 天；
- 至少生成 4 期完整草稿；
- 每期人工复核；
- 记录重复率、有效来源率、错误率、主题和地区覆盖；
- 记录误报、漏报、虚假引用和低质量来源；
- 调整阈值和来源；
- 形成试运行报告；
- 完成部署、运维、审核、发布、回滚手册；
- 打标签 `v1.0.0`。

## 开发 Agent 提示词

```text
执行 S8，使用真实公开信息，不得用完全模拟数据代替试运行。

输出：
- 4 期以上草稿及审核记录；
- 来源成功率；
- 重复事件处理情况；
- 主题/地区/证据等级分布；
- LLM 失败和降级次数；
- 采购字段完整率；
- 人工修改类型统计；
- 遗留问题和 V1.1 建议。

Git：
git checkout main
git pull --ff-only
git checkout -b release/v1.0.0
git add .
git diff --cached
git commit -m "release: prepare low-altitude observer v1.0.0"
git push -u origin release/v1.0.0

通过最终审查后方可打 tag。
```

## 验收门禁

- 真实生成不少于 4 期；
- 无重大虚假引用；
- 无刊期重叠；
- 关键故障有降级；
- 人工审核可执行；
- 文档齐全；
- 版本可回滚。

---

## 12. 审查节点与审查 Agent 提示词

### R1：架构与部署审查（S0—S1 后）

```text
你是独立审查 Agent，请审查 S0—S1。
重点检查 License、upstream、最小侵入扩展、Compose 可重复部署、数据库端口、worker/backend/crawler 依赖、默认密码、健康检查、备份回滚、Git 无关修改。
必须实际读取代码、Compose、环境变量模板和测试输出。
按 P0/P1/P2 输出；P0 未清零不得进入 S2。
```

### R2：信源、刊期与数据质量审查（S2—S4 后）

```text
审查六大主题、地区、语言、证据等级、A/B/C 标注、采购原始公告、72 小时连续窗口、并发幂等、停机补偿、聚类误合并、C 级门禁和入选/淘汰解释。
运行测试并抽查不少于 30 条证据和 10 个事件簇。
输出 P0/P1/P2、复现步骤、修复建议和是否放行。
```

### R3：内容与发布流程审查（S5—S6 后）

```text
检查 LLM 是否只输出 JSON、Schema 是否真正执行、判断是否绑定 evidenceIds、数字和日期是否可追溯、无效引用是否被阻断、LLM 失败是否安全降级、审核流程是否可绕过、三种格式是否一致、已发布内容是否可无痕覆盖。
必须构造恶意和异常输入。
```

### R4：安全、试运行与最终验收（S7—S8 后）

```text
检查 SSRF、XSS、NoSQL 注入、越权、密钥泄漏、内部端口暴露、备份恢复、重试风暴、成本失控、14 天运行记录、至少 4 期真实草稿、刊期连续性和文档交付。
结论只能为 PASS、PASS WITH CONDITIONS 或 FAIL。
所有 P0 必须清零。
```

---

## 13. 测试矩阵

| 类别 | 必测场景 |
|---|---|
| 刊期 | 正常、跨月、跨年、重复触发、并发触发、停机补偿 |
| 来源 | RSS 错误、HTML 变化、API 字段变化、超时、403、429 |
| 聚类 | 同事件多报道、标题相似但事件不同、多语言同事件 |
| 证据 | A/B/C 混合、原始来源缺失、冲突数字、过期公告 |
| LLM | 超时、空响应、非 JSON、虚假 evidenceId、超长内容 |
| 审核 | 退回、批准、批准后修改、越权、并发编辑 |
| 发布 | 导出失败、链接失效、重复发布、修订版 |
| 安全 | SSRF、XSS、NoSQL 注入、弱密码、Token 泄漏 |
| 运维 | Mongo、Redis、Qdrant、worker 故障 |
| 恢复 | 数据、配置、刊期和版本回滚 |

---

## 14. 量化验收指标

### 14.1 强制指标

- 刊期窗口重叠率：0；
- 相同窗口重复正式刊期：0；
- 草稿绕过审核直接发布：0；
- 无证据关键判断：0；
- C 级单独支撑关键行业信号：0；
- 真实密钥进入 Git：0；
- 数据库公网直接暴露：0；
- 已发布内容无审计修改：0。

### 14.2 试运行指标

- 连续运行不少于 14 天；
- 完整刊期不少于 4 期；
- 来源成功率按来源类型统计；
- 重复事件率提供计算口径；
- 采购字段完整率分别统计；
- 人工修改按事实错误、表达、结构、来源补充分组；
- LLM 故障时仍能形成可审核基础稿；
- 桌面和手机端均可审核和阅读。

---

## 15. 人工复核要求

每期审核必须检查：

- 标题和摘要是否夸大；
- 核心数字是否一致；
- 政策是否区分拟议、征求意见、正式发布和生效；
- 企业信息是否区分计划、试点、量产和商业交付；
- 招标截止时间是否正确；
- 原始链接是否可打开；
- 业务启示是否超出证据；
- 是否泄露内部信息；
- 是否存在政治、法律、贸易和制裁风险表述。

若审核超时：系统不得自动发布，状态保持 `REVIEW_REQUIRED`，发送内部提醒，必要时标记延期。

---

## 16. 最终交付物

1. 完整 Git 仓库；
2. 上游关系和许可证文件；
3. Docker Compose 部署配置；
4. `observer-publisher` 服务；
5. 全球信源注册表；
6. 六大主题和地区分类；
7. 三日刊调度和状态机；
8. 证据质量管线；
9. JSON Schema 和 Prompt；
10. Markdown/HTML/JSON 模板；
11. 审核后台；
12. 刊期归档页面；
13. 自动化测试；
14. 安全测试报告；
15. 14 天试运行报告；
16. 至少 4 期真实草稿；
17. 部署、运维、审核、发布和回滚手册；
18. V1.0 版本说明和 Git Tag。

---

## 17. 完成定义

只有同时满足以下条件，项目才可认定为 V1.0 完成：

- 技术闭环可运行；
- 刊期连续、幂等；
- 信源可维护；
- 证据可追溯；
- LLM 不能脱离证据输出；
- 人工审核不可绕过；
- 三种格式可交付；
- 安全与备份通过；
- 真实试运行通过；
- 交付文档完整；
- 所有 P0 缺陷清零。
