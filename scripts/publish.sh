#!/usr/bin/env bash
# 创建 GitHub 仓库 hdhaven-db 并按 Muvyo 规范签名发布插件。
# 前提：
#   1. 已授权 GitHub（环境变量 GITHUB_TOKEN 可用）
#   2. 已在 Muvyo「第三方插件 → 开发者」领取作者证书 muvyo-signing.json
#      （放在仓库根目录，或通过 SIGNING_CREDENTIAL 指定其绝对路径）
#   3. 已安装 cryptography（pip3 install cryptography）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

REPO_NAME="hdhaven-db"
DESCRIPTION="一款基于mv实现的栖影订阅助手插件，包含签到、订阅、搜索、解锁等"
PLUGIN_VERSION="1.0.0"
CREDENTIAL="${SIGNING_CREDENTIAL:-./muvyo-signing.json}"

if [ -z "${GITHUB_TOKEN:-}" ]; then
  echo "错误：未检测到 GITHUB_TOKEN，请先在 CodeBuddy 设置页面的「连接器」授权 GitHub。" >&2
  exit 1
fi

if [ ! -f "$CREDENTIAL" ]; then
  echo "错误：缺少签名凭据 $CREDENTIAL。请在 Muvyo「第三方插件 → 开发者」领取作者证书。" >&2
  exit 1
fi

if ! python3 -c "import cryptography" 2>/dev/null; then
  echo "错误：请先安装 cryptography：pip3 install cryptography" >&2
  exit 1
fi

USER="$(curl -fsS -H "Authorization: Bearer ${GITHUB_TOKEN}" \
  "https://api.github.com/user" | python3 -c 'import json,sys;print(json.load(sys.stdin)["login"].lower())')"
PLUGIN_ID="${USER}.${REPO_NAME}"
echo "GitHub 用户：$USER；插件 ID：$PLUGIN_ID"

# 1. 创建 GitHub 仓库（已存在则跳过）
HTTP_CODE="$(curl -s -o /tmp/hdhaven_create_repo.json -w '%{http_code}' \
  -X POST -H "Authorization: Bearer ${GITHUB_TOKEN}" -H "Accept: application/vnd.github+json" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"${REPO_NAME}\",\"description\":\"${DESCRIPTION}\",\"public\":true,\"auto_init\":false}" \
  "https://api.github.com/user/repos")"
if [ "$HTTP_CODE" = "201" ]; then
  echo "已创建仓库：https://github.com/${USER}/${REPO_NAME}"
elif [ "$HTTP_CODE" = "422" ]; then
  echo "仓库已存在，继续使用：https://github.com/${USER}/${REPO_NAME}"
else
  echo "创建仓库失败（HTTP $HTTP_CODE）：" >&2
  cat /tmp/hdhaven_create_repo.json >&2
  exit 1
fi

# 2. 按作者命名空间准备源码目录
if [ ! -d "src/${PLUGIN_ID}" ]; then
  rm -rf "src/${PLUGIN_ID}"
  mkdir -p "src/${PLUGIN_ID}"
  cp src/hdhaven-db/manifest.json src/hdhaven-db/main.js src/hdhaven-db/README.md "src/${PLUGIN_ID}/"
fi
python3 - "$PLUGIN_ID" "$PLUGIN_VERSION" <<'PY'
import json, sys
plugin_id, version = sys.argv[1], sys.argv[2]
path = f"src/{plugin_id}/manifest.json"
with open(path, encoding="utf-8") as f:
    data = json.load(f)
data["id"] = plugin_id
data["author"] = plugin_id.split(".")[0]
data["version"] = version
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
print("已设置 manifest.id =", plugin_id)
PY

# 3. 签名插件（默认加密，不使用 --no-encrypt）
if [ ! -f mv_addon.py ]; then
  echo "错误：缺少 mv_addon.py，请在 Muvyo 开发者页下载签名脚本放到仓库根目录。" >&2
  exit 1
fi
python3 mv_addon.py sign "./src/${PLUGIN_ID}" -c "$CREDENTIAL" -o .
python3 mv_addon.py verify "./plugins/${PLUGIN_ID}"

# 4. 初始化仓库索引签名（仅首次）
INDEX_SIGN=".claude/skills/muvyo-addon-publish/scripts/sign_index.py"
if ! python3 -c "import json;d=json.load(open('index.json'));assert d.get('public_key')" 2>/dev/null; then
  if [ ! -f repo-signing.pem ]; then
    python3 "$INDEX_SIGN" init-key --key repo-signing.pem
  fi
fi
python3 "$INDEX_SIGN" sign --key repo-signing.pem
python3 "$INDEX_SIGN" verify

# 5. 初始化 Git 并只暂存允许的文件
if [ ! -d .git ]; then
  git init -b main
fi
git config core.hooksPath .githooks
git remote remove origin 2>/dev/null || true
git remote add origin "https://oauth2:${GITHUB_TOKEN}@github.com/${USER}/${REPO_NAME}.git"
git add .gitignore .githooks .claude README.md scripts index.json index.json.sig plugins
git status --short
git commit -m "发布 ${PLUGIN_ID} ${PLUGIN_VERSION}" || true
git push -u origin main
# 不在本地 Git 配置中保留令牌
git remote set-url origin "https://github.com/${USER}/${REPO_NAME}.git"

echo "完成。请在 Muvyo「第三方插件 → 插件仓库」添加 https://github.com/${USER}/${REPO_NAME}"
