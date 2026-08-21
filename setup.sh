#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#  Rime (鼠须管) + 雾凇拼音 一键安装脚本
#  含：小鹤双拼 / 中英混输 / 英文半角符号 / 前后鼻音模糊音
#      / Shift切换 / 逗号句号翻页 / apathy 皮肤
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
# 小鹤双拼适配：英文派生、部件拆字反查的拼写规则切换为双拼
rime_dir="$RIME_DIR" bash rime-install iDvel/rime-ice:others/recipes/config:schema=double_pinyin_flypy

echo "==> [5/5] 写入自定义配置文件"
mkdir -p "$RIME_DIR"

# 双拼方案的自定义短语文件（方案引用它但 rime-ice 不自动创建）
# 中文词条编码是全拼缩写，双拼下打不出但无害；英文词条照常生效
if [ ! -f "$RIME_DIR/custom_phrase_double.txt" ] && [ -f "$RIME_DIR/custom_phrase.txt" ]; then
  cp "$RIME_DIR/custom_phrase.txt" "$RIME_DIR/custom_phrase_double.txt"
fi

# ---- default.custom.yaml：方案列表 + 英文半角符号 + Shift 切换 + 翻页 ----
cat > "$RIME_DIR/default.custom.yaml" <<'EOF'
patch:
  # 输入方案：小鹤双拼为主，全拼备用（Ctrl+` 或 F4 临时切换）
  schema_list:
    - schema: double_pinyin_flypy
    - schema: rime_ice

  # 符号改成英文半角（写代码用，全拼/双拼共用）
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

  # 左右 Shift 上屏英文并切换中英文
  ascii_composer/switch_key:
    Shift_L: commit_code
    Shift_R: commit_code

  # 逗号/句号翻页
  key_binder/bindings/+:
    - { when: paging, accept: comma, send: Page_Up }
    - { when: has_menu, accept: period, send: Page_Down }
EOF

# ---- rime_ice.custom.yaml（全拼）：前后鼻音模糊音 ----
cat > "$RIME_DIR/rime_ice.custom.yaml" <<'EOF'
patch:
  # 前后鼻音模糊（双向，全拼方案）
  speller/algebra/+:
    - derive/([ei])n$/$1ng/     # en => eng, in => ing
    - derive/([ei])ng$/$1n/     # eng => en, ing => in
EOF

# ---- double_pinyin_flypy.custom.yaml（小鹤双拼）：前后鼻音模糊音 ----
# 双拼下模糊音规则必须插到键位变换规则之前，不能用 /+ 追加
cat > "$RIME_DIR/double_pinyin_flypy.custom.yaml" <<'EOF'
patch:
  "speller/algebra/@before 0": derive/([ei])n$/$1ng/     # en => eng, in => ing
  "speller/algebra/@before 1": derive/([ei])ng$/$1n/     # eng => en, ing => in
EOF

# ---- squirrel.custom.yaml：皮肤 ----
cat > "$RIME_DIR/squirrel.custom.yaml" <<'EOF'
patch:
  style:
    color_scheme: apathy
EOF

echo ""
echo "============================================================"
echo " ✅ 安装完成！默认方案是小鹤双拼，接下来手动操作："
echo " 1. 注销并重新登录（首次安装才需要，让系统识别输入法）"
echo " 2. 系统设置 → 键盘 → 输入法 → + → 添加「鼠须管 Squirrel」"
echo " 3. 菜单栏鼠须管图标 → 重新部署（Deploy）"
echo " 4. 双拼有 1~2 周适应期；不习惯可 Ctrl+\` 临时切回全拼"
echo "============================================================"
