# hdhaven-db

> 一款基于mv实现的栖影订阅助手插件，包含签到、订阅、搜索、解锁等。

本仓库是 [Muvyo](https://muvyo.com/docs) 第三方插件仓库，遵循 [Muvyo 第三方插件开发指南](https://github.com/thsrite/muvyo-addon-guide)。按官方规范，仓库只发布**加密并签名后的插件产物**（`index.json`、`index.json.sig`、`plugins/<插件ID>/`），`src/` 源码与签名凭据不提交。

- 插件 ID：`fangxb-13-x.hdhaven-db`
- 仓库地址：`https://github.com/fangxb-13-x/hdhaven-db`

## 安装

在 Muvyo「设置中心 → 插件 → 第三方插件 → 插件仓库」添加：

```
https://github.com/fangxb-13-x/hdhaven-db
```

安装时确认联网范围（`hdhaven.com`、`*.hdhaven.com`）与使用的 Muvyo 服务（TMDB 识别、推送订阅、检查网盘分享），到插件设置填写栖影 OPENAPI 令牌并启用定时任务。

## 功能

| 能力 | Muvyo 契约 | 说明 |
|---|---|---|
| 账号信息 | `account` | 展示积分、会员、今日签到状态 |
| 每日签到 | `tasks` (`checkin`) | 普通 / 赌狗签到，当日去重，结果推送签到通知 |
| 资源搜索 | `search` | 按 TMDB 查询栖影网盘资源与磁力，参与订阅与洗版 |
| 积分解锁 | `resolve` | 用户确认或订阅积分上限内解锁分享链接，结构化错误区分是否扣分 |
| 订阅转存 | `mv.subscription.push` | 定时巡检将解锁成功的资源交给 Muvyo 订阅并转存到已配网盘 |
| 链接解析 | `parseLink` | 转发栖影资源页链接给机器人时解析资源 |

## 接口来源与核对

栖影个人中心 `https://hdhaven.com/me#api-docs` 需要登录才能查看，本插件默认端点依据以下公开可核实信息整理：

- 站点对程序访问网页接口的响应：`{"code":"BROWSER_REQUIRED","message":"网页接口仅供浏览器访问，程序接入请使用 OPENAPI 授权"}`；
- 开源社区对栖影接口的公开实现（[MoviePilot-Plugins HDHaven 渠道](https://github.com/odomu/MoviePilot-Plugins/tree/main/plugins.v2/cloudsubscribe/search/hdhaven)）：`/api/auth/me`、`/api/account/checkin`、`/api/account/checkin/gamble`、`/api/resources/{type}/{tmdb_id}`、`/api/magnets/{type}/{tmdb_id}`、`/api/resources/{slug}`、`/api/resources/unlock`。

栖影已要求程序接入改用 **OPENAPI 授权**。如果你的 `/me#api-docs` 中 OpenAPI 路径或鉴权头与上述不同，无需改代码：在插件设置里通过「接口路径前缀」或「自定义接口路径（JSON）」覆盖即可，详见插件 README（已随加密产物一并打包）。

## 开发者

源码位于本地 `src/fangxb-13-x.hdhaven-db/`（`manifest.json`、`main.js`、`README.md`），已按模板被 `.gitignore` 忽略，仅用于本地开发，请自行备份。

准备工作：

1. 在 Muvyo「第三方插件 → 开发者」用 GitHub 账号领取作者证书（下载 `muvyo-signing.json` 和 `mv_addon.py`），证书命名空间为 `fangxb-13-x`，插件 ID 必须以 `fangxb-13-x.` 开头。凭据与私钥绝不提交。
2. 安装依赖：`pip3 install cryptography Pillow`。
3. 启用提交检查：`git config core.hooksPath .githooks`。
4. 签名插件：`python3 mv_addon.py sign ./src/fangxb-13-x.hdhaven-db -o .`（默认加密，不使用 `--no-encrypt`）。
5. 首次发布初始化仓库索引私钥（仅一次，私钥不提交）：`python3 .claude/skills/muvyo-addon-publish/scripts/sign_index.py init-key --key repo-signing.pem`
6. 签名并验证索引：`python3 .claude/skills/muvyo-addon-publish/scripts/sign_index.py sign --key repo-signing.pem` 与 `verify`。
7. 只提交 `index.json`、`index.json.sig`、`plugins/` 与仓库配置文件，推送后即可在 Muvyo 中安装。

一键发布脚本：`SIGNING_CREDENTIAL=/path/to/muvyo-signing.json bash scripts/publish.sh`（凭据可留在原下载目录，不必复制到仓库，脚本只把路径交给签名工具）。

发布技能说明见 [.claude/skills/muvyo-addon-publish/SKILL.md](.claude/skills/muvyo-addon-publish/SKILL.md)。

## 许可

模板与示例遵循上游约定（MIT-0 / MIT / CC BY 4.0，见 [开发指南](https://github.com/thsrite/muvyo-addon-guide)）。本仓库发布的插件为加密签名产物，不含明文源码。
