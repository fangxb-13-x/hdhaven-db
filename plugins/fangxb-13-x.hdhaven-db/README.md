# 栖影订阅助手（HDHaven Addon）

一款基于 Muvyo 实现的栖影订阅助手插件，包含签到、订阅、搜索、解锁等能力。

本版本（1.2.0）已按[官方 OpenAPI 3.1 规范](https://hdhaven.com/api/openapi/spec)（HDHaven OPENAPI 2.5.0）复核实现，不再依赖受限的网页接口。

## 功能

- **账号信息**：在插件设置页展示栖影账号、积分、会员状态、今日签到状态与当日剩余调用额度。
- **每日签到**：定时任务支持普通签到与赌狗签到，结果推送到 Muvyo 签到通知，当天自动去重。
- **资源搜索**：按关键词或 TMDB ID 调用官方 `GET /api/openapi/v1/resources`，并透传清晰度、季集等筛选参数，出现在 Muvyo 资源搜索、订阅与机器人搜索的来源中。
- **积分解锁**：官方搜索与详情不下放分享地址，需积分的资源先返回解锁令牌，由 Muvyo 在用户确认或积分上限内调用 `POST /api/openapi/v1/resources/{slug}/unlock`；请求携带 `max_points` 限制单次积分消耗，结构化错误严格区分「确定未扣分」与「可能已扣分」。
- **订阅与转存**：解锁得到的分享地址交给 Muvyo 按已配置的网盘转存；定时巡检可将命中资源推送给订阅。
- **链接解析**：转发栖影资源页链接给 Muvyo 机器人时，可解析出对应资源。

## 配置：获取官方应用凭证与用户令牌

1. 登录栖影个人中心 [API 文档](https://hdhaven.com/me#api-docs)，按流程「申请应用 → 管理员审核 → 签发应用凭证」：
   - 提交应用用途、所需权限；本插件所需 scope 至少为 `account:read`、`checkin:write`、`resources:read`、`resources:unlock`；回调白名单可填自有地址；**建议不登记出口 IP**（否则 Muvyo 服务器出口 IP 必须与登记值一致，会导致请求被拒）。
   - 审核通过后保存应用编号（`client_id` / `HDHAVEN_APP_ID`）与应用凭证（`hda_` 开头）。
2. 完成用户 OAuth 授权并换取长期有效的用户访问令牌（`hdt_` 开头）：
   - 按 `/me#api-docs` 的「调用示例」或官方 SDK（Node.js `@hdhaven/openapi`、Python `hdhaven-openapi` 2.5.0，支持授权地址生成与 PKCE S256）执行一次授权流程；
   - 授权地址 `https://hdhaven.com/oauth/authorize`，参数 `response_type=code`、`client_id`、`redirect_uri`、`scope`、`state`、可选 PKCE；授权码 10 分钟内有效且仅能用一次；
   - 用 `POST https://hdhaven.com/api/openapi/oauth/token` 携带 `X-HDHaven-App-Key` 与 `grant_type=authorization_code`、`code`、`redirect_uri`、`code_verifier` 换取 `access_token`。
3. 在插件设置中分别填入「应用凭证（App Key）」与「用户访问令牌（Access Token）」，每次请求会自动携带 `X-HDHaven-App-Key` 与 `Authorization: Bearer` 两个认证头。
4. 按需设置「单次解锁积分上限」（即 `max_points`，默认 10，设为 0 则仅解锁免费资源）、签到方式、查询网盘类型与单次结果上限（1–50）；在插件设置中手动开启「栖影每日签到」「订阅资源巡检」定时任务。巡检关键词每行一个，按官方 `q=` 参数搜索。

## 默认接口路径（前缀 `/api/openapi/v1`）

| 用途 | 默认路径 |
|---|---|
| 账户信息 | `GET /api/openapi/v1/me` |
| 每日签到 | `POST /api/openapi/v1/checkin` |
| 赌狗签到 | `POST /api/openapi/v1/checkin/gamble` |
| 搜索站内资源 | `GET /api/openapi/v1/resources?q=...` 或 `?tmdb_id=...&type=...`（另支持 `season`、`episode`、`resolution`、`pan`、`page_size` 等） |
| 资源详情 | `GET /api/openapi/v1/resources/{slug}` |
| 解锁并获取地址 | `POST /api/openapi/v1/resources/{slug}/unlock`，正文 `{"max_points":10}` |

如需覆盖端点，可在「自定义接口路径（JSON）」中逐条指定，支持 `{slug}` 占位符。

## 额度与错误说明

- 账号每日调用额度按等级 200–2,000 次（年卡 5,000 次、永久会员不限）；解锁每 10 分钟 10 次；签到与读取 `/me` 不计入每日次数。
- 应用凭证有效 365 天；用户令牌长期有效，直至在 OPENAPI 撤销、重新授权或账号不可用。
- 签到重复调用返回 HTTP 200 且 `already_checked_in: true`，不重复发奖；解锁响应 `url` 可能含多条以换行分隔的地址，插件取首条有效地址；`Resource` 不含分享地址与提取码，大小以 `share_size`（如 `12.5 GB`，1024 进制）表示。
- 错误按官方响应正文 `code` 判断：`401 / APP_REQUIRED / INVALID_APP_CREDENTIAL / INVALID_ACCESS_TOKEN`、`403 / APP_UNAVAILABLE / ACCOUNT_UNAVAILABLE / TOKEN_APPLICATION_MISMATCH / APP_USER_DENIED / APP_IP_DENIED / INSUFFICIENT_SCOPE`、`429 / RATE_LIMITED / DAILY_QUOTA_EXCEEDED` 等视为授权或限流问题；`402 / INSUFFICIENT_POINTS`、`404 / RESOURCE_NOT_FOUND`、`409 / PRICE_EXCEEDS_LIMIT` 视为明确未扣分；网络异常或 5xx 一律按「可能已扣分」处理并提示核对积分流水。

## 权限与隐私

- 联网范围仅限 `hdhaven.com` 及其子域名；插件不接触网盘账号凭据。
- 使用 Muvyo 服务：推送订阅、检查网盘分享（均需管理员安装时确认）。
- 应用凭证与用户令牌仅保存在 Muvyo 插件配置中，不写入日志。

## 风险提示

- 赌狗签到可能扣除积分；积分解锁会消耗栖影积分，定时巡检默认关闭自动解锁，请合理设置 `max_points` 与预算。
- 请仅接入你有权访问与分发的资源来源，遵守栖影与 Muvyo 的服务条款。
