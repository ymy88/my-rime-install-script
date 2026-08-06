#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#  Rime (鼠须管) + 雾凇拼音 一键安装脚本
#  含：英文半角符号 / 前后鼻音模糊音 / Shift切换 / 逗号句号翻页
#      / apathy 皮肤
# ============================================================

PLUM_DIR="$HOME/Projects/rime-plum"
RIME_DIR="$HOME/Library/Rime"

echo "==> [1/5] 检查 Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  echo "错误：未检测到 Homebrew，请先安装 Homebrew 后再运行本脚本。" >&2
  echo "安装方式见：https://brew.sh" >&2
  exit 1
fi

echo "==> [2/5] 安装鼠须管 Squirrel"
if [ ! -d "/Library/Input Methods/Squirrel.app" ]; then
  brew install --cask squirrel
else
  echo "鼠须管已安装，跳过。"
fi

echo "==> [3/5] 安装 plum 到 $PLUM_DIR"
mkdir -p "$(dirname "$PLUM_DIR")"
if [ ! -d "$PLUM_DIR/.git" ]; then
  git clone --depth=1 https://github.com/rime/plum.git "$PLUM_DIR"
else
  echo "plum 已存在，拉取更新..."
  git -C "$PLUM_DIR" pull --ff-only || true
fi

echo "==> [4/5] 安装雾凇拼音 (rime-ice) 完整配置"
cd "$PLUM_DIR"
rime_dir="$RIME_DIR" bash rime-install iDvel/rime-ice:others/recipes/full

echo "==> [5/5] 写入自定义配置文件"
mkdir -p "$RIME_DIR"

# ---- rime_ice.custom.yaml：英文半角符号 + 前后鼻音模糊音 ----
cat > "$RIME_DIR/rime_ice.custom.yaml" <<'EOF'
patch:
  # 符号改成英文半角（写代码用）
  punctuator/half_shape/+:
    "`": "`"
    "~": "~"
    "[": "["
    "]": "]"
    "{": "{"
    "}": "}"
    "\\": "\\"
    "<": "<"
    ">": ">"
    "'": "'"
    '"': '"'

  # 前后鼻音模糊（双向）
  speller/algebra/+:
    - derive/([ei])n$/$1ng/     # en => eng, in => ing
    - derive/([ei])ng$/$1n/     # eng => en, ing => in
EOF

# ---- default.custom.yaml：Shift 切换 + 逗号句号翻页 ----
cat > "$RIME_DIR/default.custom.yaml" <<'EOF'
patch:
  # 左右 Shift 上屏英文并切换中英文
  ascii_composer/switch_key:
    Shift_L: commit_code
    Shift_R: commit_code

  # 逗号/句号翻页
  key_binder/bindings/+:
    - { when: paging, accept: comma, send: Page_Up }
    - { when: has_menu, accept: period, send: Page_Down }
EOF

# ---- squirrel.custom.yaml：皮肤 ----
cat > "$RIME_DIR/squirrel.custom.yaml" <<'EOF'
patch:
  style:
    color_scheme: apathy
EOF

echo ""
echo "============================================================"
echo " ✅ 安装完成！接下来手动操作："
echo " 1. 注销并重新登录（首次安装才需要，让系统识别输入法）"
echo " 2. 系统设置 → 键盘 → 输入法 → + → 添加「鼠须管 Squirrel」"
echo " 3. 菜单栏鼠须管图标 → 重新部署（Deploy）"
echo "============================================================"
