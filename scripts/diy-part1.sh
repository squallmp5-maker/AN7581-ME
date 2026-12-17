#!/bin/bash
# diy-part1.sh — 拉取 AN7581-ME 需要的第三方软件包到 package/custom
# 运行目录：上游源码根目录 (openwrt/)；时机：foeds install + 上游 customize.sh 之后、.config 之前。
#
# 说明：
#   - PassWall / OpenClash / ddns-go / luci-app-dockerman 等由 ImmortalWrt feeds 提供，
#     不在此重复拉取，由 configs/common.config 与 configs/docker.config 启用。
#   - 下列包不在官方 feed，从上游仓库选择性拉取（避免整仓 feed 开销）：
#       * easytier / easytier-noweb / luci-app-easytier  (kenzok8/small-package)
#       * ddnsto / luci-app-ddnsto                       (kenzok8/small-package)
#       * QModem（整个仓库作为本地 feed，由 workflow 单独索引）
set -u

PKG_DIR="package/custom"
mkdir -p "$PKG_DIR"

# ---- kenzok8/small-package：一次性浅克隆，取其中多个包 ----
# 注意：luci-app-easytier 的 Makefile 需要 ../version.mk，必须放到 package/custom/version.mk
KZ_TMP="$(mktemp -d)/small"
if git clone --depth 1 -b main https://github.com/kenzok8/small-package.git "$KZ_TMP" >/dev/null 2>&1; then
  for p in easytier easytier-noweb luci-app-easytier ddnsto luci-app-ddnsto; do
    if [ -f "$KZ_TMP/$p/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -r "$KZ_TMP/$p" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (kenzok8/small-package)"
    else
      echo "::warning::kenzok8 源未找到 $p，跳过"
    fi
  done
  if [ -f "$KZ_TMP/version.mk" ]; then
    cp -f "$KZ_TMP/version.mk" "$PKG_DIR/version.mk" 2>/dev/null || true
  fi
else
  echo "::warning::kenzok8/small-package 拉取失败，EasyTier / ddnsto 将不可用"
fi

# ---- QModem：整个仓库作本地 feed（workflow 中追加 src-link 并 feeds install）----
QMODEM_DIR="$PKG_DIR/qmodem-feed"
if [ ! -d "$QMODEM_DIR/application/qmodem" ]; then
  rm -rf "$QMODEM_DIR"
  if git clone --depth 1 -b main https://github.com/FUjr/QModem.git "$QMODEM_DIR" >/dev/null 2>&1; then
    echo "✅ qmodem feed -> $QMODEM_DIR"
  else
    echo "::warning::QModem 拉取失败，跳过"
  fi
else
  echo "跳过 qmodem：已存在"
fi

echo "diy-part1.sh 完成"
