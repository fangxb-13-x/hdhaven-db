# 栖影订阅助手（HDHaven Addon）

一款基于 Muvyo 实现的栖影订阅助手插件，包含签到、订阅、搜索、解锁等能力。

## 功能

- **账号信息**：在插件设置页顶部显示栖影账号、积分、会员状态与今日签到状态。
- **每日签到**：定时任务支持普通签到与赌狗签到，结果推送到 Muvyo 签到通知，当天自动去重。
- **资源搜索**：按 TMDB 编号检索栖影网盘资源与原生磁力，出现在 Muvyo 资源搜索、订阅与机器人搜索的来源中。
- **积分解锁**：需积分的资源先返回解锁令牌，由 Muvyo 在用户确认或订阅积分上限内调用解锁，支持结构化错误提示避免误判扣分。
- **订阅与转存**：解锁得到的分享链接交给 Muvyo 按已配置的网盘转存；定时巡检可将命中资源推送给订阅。
- **链接解析**：转发栖影资源页链接给 Muvyo 机器人时，可解析出对应资源。

## 配置

1. 在栖影个人中心 `https://hdhaven.com/me#api-docs`（或 `/me#openapi`）申请 OPENAPI 授权，将令牌填入「OPENAPI 令牌」。
2. 按文档选择令牌请求头（`Authorization: Bearer` 或 `X-API-Key`），如接口路径与默认不同，用「接口路径前缀」或「自定义接口路径（JSON）」覆盖。
3. 旧版网页 Cookie 方式仅作兼容；栖影已限制网页接口仅供浏览器访问，返回 `BROWSER_REQUIRED` 时请改用 OPENAPI 授权。
4. 在插件设置中手动开启「栖影每日签到」「订阅资源巡检」定时任务。

### 默认接口路径

| 用途 | 默认路径（前缀 `/api`） |
|---|---|
| 账号信息 | `GET /api/auth/me` |
| 普通签到 | `POST /api/account/checkin` |
| 赌狗签到 | `POST /api/account/checkin/gamble` |
| 影视关联资源 | `GET /api/resources/{type}/{tmdb_id}` |
| 原生磁力 | `GET /api/magnets/{type}/{tmdb_id}` |
| 资源详情 / 预览 | `GET /api/resources/{slug}` |
| 积分解锁 | `POST /api/resources/unlock` |

如栖影 OPENAPI 文档中的路径不同，可在「自定义接口路径（JSON）」中逐条覆盖，例如：

```json
{
  "me": "/api/open/account/profile",
  "checkin": "/api/open/account/checkin",
  "checkin_gamble": "/api/open/account/checkin/gamble",
  "resources": "/api/open/resources/{type}/{tmdb_id}",
  "magnets": "/api/open/magnets/{type}/{tmdb_id}",
  "detail": "/api/open/resources/{slug}",
  "unlock": "/api/open/resources/unlock"
}
```

## 权限与隐私

- 联网范围仅限 `hdhaven.com` 及其子域名；插件不接触网盘账号凭据。
- 使用 Muvyo 服务：TMDB 识别、推送订阅、检查网盘分享（均需管理员安装时确认）。
- 令牌与 Cookie 仅保存在 Muvyo 插件配置中，不写入日志。

## 风险提示

- 赌狗签到可能扣除积分；积分解锁会消耗栖影积分，定时巡检默认关闭自动解锁，请合理设置每日积分上限。
- 请仅接入你有权访问与分发的资源来源，遵守栖影与 Muvyo 的服务条款。
