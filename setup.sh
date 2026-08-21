#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#  Rime (鼠须管) + 雾凇拼音 一键安装脚本
#  含：小鹤双拼 / 中英混输 / 英文半角符号 / 前后鼻音模糊音
#      / Shift切换 / 逗号句号翻页 / apathy 皮肤
# ============================================================

PLUM_DIR="$HOME/Projects/rime-plum"
RIME_DIR="$HOME/Library/Rime"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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

echo "==> [5/5] 安装自定义配置文件"
mkdir -p "$RIME_DIR"

# 仓库内的 *.custom.yaml 全部拷入 Rime 用户目录
# - default.custom.yaml              方案列表/半角符号/Shift切换/翻页
# - double_pinyin_flypy.custom.yaml  小鹤双拼：前后鼻音模糊音
# - rime_ice.custom.yaml             全拼备用：前后鼻音模糊音
# - squirrel.custom.yaml             皮肤
for f in "$SCRIPT_DIR"/*.custom.yaml; do
  cp -f "$f" "$RIME_DIR/"
done

# 双拼方案的自定义短语文件（方案引用它但 rime-ice 不自动创建）
# 中文词条编码是全拼缩写，双拼下打不出但无害；英文词条照常生效
if [ ! -f "$RIME_DIR/custom_phrase_double.txt" ] && [ -f "$RIME_DIR/custom_phrase.txt" ]; then
  cp "$RIME_DIR/custom_phrase.txt" "$RIME_DIR/custom_phrase_double.txt"
fi

echo ""
echo "============================================================"
echo " ✅ 安装完成！默认方案是小鹤双拼，接下来手动操作："
echo " 1. 注销并重新登录（首次安装才需要，让系统识别输入法）"
echo " 2. 系统设置 → 键盘 → 输入法 → + → 添加「鼠须管 Squirrel」"
echo " 3. 菜单栏鼠须管图标 → 重新部署（Deploy）"
echo " 4. 双拼有 1~2 周适应期；不习惯可 Ctrl+\` 临时切回全拼"
echo "============================================================"
