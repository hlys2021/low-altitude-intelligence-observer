# 基线与目标架构

## 当前上游基线

```mermaid
flowchart LR
    Browser["用户/管理员浏览器"] --> Gateway["Nginx gateway :80"]
    Gateway --> Web["frontend"]
    Gateway --> Admin["admin-web"]
    Web --> Backend["NestJS backend"]
    Admin --> Backend
    Crawler["NestJS crawler"] --> Backend
    Backend --> Mongo[(MongoDB)]
    Backend --> Redis[(Redis/BullMQ)]
    Backend --> Qdrant[(Qdrant)]
    Worker["NestJS worker"] --> Mongo
    Worker --> Redis
    Worker --> Qdrant
    Worker --> Chat["Chat API"]
    Worker --> Embed["Embedding API"]
```

## V1.0 目标扩展

```mermaid
flowchart LR
    Admin["admin-web 审核与发布控制"] --> Publisher["observer-publisher"]
    Publisher --> InternalAPI["ClueArk 鉴权只读内部 API"]
    InternalAPI --> Backend["ClueArk backend"]
    Publisher --> ObserverDB[(observer 独立数据库/账号)]
    Publisher --> Queue[(Redis/BullMQ)]
    Publisher --> Chat["结构化 Chat API"]
    Publisher --> Export["Markdown / HTML / JSON"]
    Export --> Archive["版本化归档"]
```

## 边界约束

- `observer-publisher` 不读取 ClueArk 内部 MongoDB 集合。
- 证据由最小化、只读、鉴权、分页、限流的内部 HTTP API 提供。
- 相似检索继续复用 Qdrant 服务，不在 HTTP 请求中执行全量余弦计算。
- observer 数据使用独立数据库和最小权限账号，不与 ClueArk 业务集合耦合。
- 公开入口只允许 gateway；MongoDB、Redis、Qdrant、backend 和 crawler 不直接暴露公网。
- 自动化只能生成草稿；公开发布必须由授权人员从 `APPROVED` 状态人工触发。
