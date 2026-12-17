#!/bin/bash
# diy-part1.sh — 拉取 AN7581-ME 需要的第三方软件包到 package/custom
# 运行目录：上游源码根目录 (openwrt/)；时机：feeds install + 上游 customize.sh 之后、.config 之前。
#
# 说明：
#   - PassWall / OpenClash / ddns-go / luci-app-dockerman 等由 ImmortalWrt feeds 提供，
#     不在此重复拉取，由 configs/common.config 与 configs/docker.config 启用。
#   - 下列包不在官方 feed，从上游仓库选择性拉取（避免整仓 feed 开销）：
#       * easytier / easytier-noweb / luci-app-easytier  (kenzok8/small-package)
#       * ddnsto / luci-app-ddnsto                       (kenzok8/small-package)
#   - luci-app-airoha-npu：上游内置 v1.0.1，这里替换为 Enceka 改进版
#     （默认 feature/qdma-cma-pool 分支；可用 NPU_LUCI_REF 指定其它分支/tag）
#   - xxeasymesh / luci-app-xxeasymesh：取自 qwe-qaq/Actions-OpenWrt-AN758X 的 packages/
#   - lucky / luci-app-lucky：sirpdboy/luci-app-lucky
#   - luci-app-mosdns / geo2txt：sbwml/luci-app-mosdns v5（mosdns 本体用 feeds 5.3.3）
set -u

PKG_DIR="package/custom"
mkdir -p "$PKG_DIR"

# ---- kenzok8/small-package：一次性浅克隆，取其中多个包 ----
# 注意：luci-app-easytier 的 Makefile 需要 ../version.mk，必须放到 package/custom/version.mk
KZ_TMP="$(mktemp -d)/small"
if git clone --depth 1 -b main https://github.com/kenzok8/small-package.git "$KZ_TMP" >/dev/null 2>&1; then
  for p in easytier easytier-noweb luci-app-easytier ddnsto luci-app-ddnsto; do
    # 兼容两种布局：<p>/Makefile 或 <p>/<p>/Makefile（kenzok8 的 luci-app-easytier 为嵌套布局）
    SRC_P="$KZ_TMP/$p"
    [ -f "$SRC_P/Makefile" ] || SRC_P="$KZ_TMP/$p/$p"
    if [ -f "$SRC_P/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -r "$SRC_P" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (kenzok8/small-package)"
    else
      echo "::warning::kenzok8 源未找到 $p，跳过"
    fi
  done
  if [ -f "$KZ_TMP/version.mk" ]; then
    cp -f "$KZ_TMP/version.mk" "$PKG_DIR/version.mk" 2>/dev/null || true
  elif [ -f "$KZ_TMP/luci-app-easytier/version.mk" ]; then
    cp -f "$KZ_TMP/luci-app-easytier/version.mk" "$PKG_DIR/version.mk" 2>/dev/null || true
  fi
else
  echo "::warning::kenzok8/small-package 拉取失败，EasyTier / ddnsto 将不可用"
fi

# ---- Enceka 改进版 luci-app-airoha-npu：替换上游内置 package/luci-app-airoha-npu (v1.0.1) ----
NPU_LUCI_REPO="${NPU_LUCI_REPO:-https://github.com/Enceka/luci-app-airoha-npu.git}"
NPU_LUCI_REF="${NPU_LUCI_REF:-feature/qdma-cma-pool}"
NPU_TMP="$(mktemp -d)/luci-app-airoha-npu"
if git clone --depth 1 -b "$NPU_LUCI_REF" "$NPU_LUCI_REPO" "$NPU_TMP" >/dev/null 2>&1; then
  if [ -f "$NPU_TMP/Makefile" ]; then
    NPU_SHA="$(git -C "$NPU_TMP" rev-parse --short HEAD 2>/dev/null || echo unknown)"
    rm -rf package/luci-app-airoha-npu
    mkdir -p package/luci-app-airoha-npu
    cp -a "$NPU_TMP/." package/luci-app-airoha-npu/
    rm -rf package/luci-app-airoha-npu/.git
    echo "✅ luci-app-airoha-npu -> Enceka 版 ${NPU_LUCI_REF}@${NPU_SHA}（替换上游内置 v1.0.1）"
  else
    echo "::warning::Enceka/luci-app-airoha-npu（${NPU_LUCI_REF}）缺少 Makefile，保留上游内置版"
  fi
else
  echo "::warning::Enceka/luci-app-airoha-npu（${NPU_LUCI_REF}）拉取失败，保留上游内置版"
fi

# ============================================================================
# 以下为按 qwe-qaq/Actions-OpenWrt-AN758X 方案补入的三款插件
# ============================================================================
NEW_PKG_FAIL=0

# ---- XxEasyMesh 2.0.3：预编译 aarch64 守护进程 + LuCI（源：qwe-qaq/Actions-OpenWrt-AN758X packages/）----
XX_TMP="$(mktemp -d)/xxeasy"
if git clone --depth 1 -b main https://github.com/qwe-qaq/Actions-OpenWrt-AN758X.git "$XX_TMP" >/dev/null 2>&1; then
  XX_SHA="$(git -C "$XX_TMP" rev-parse --short HEAD 2>/dev/null || echo unknown)"
  for p in xxeasymesh luci-app-xxeasymesh; do
    if [ -f "$XX_TMP/packages/$p/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -a "$XX_TMP/packages/$p" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (qwe-qaq Actions@${XX_SHA})"
    else
      echo "::error::qwe-qaq Actions@${XX_SHA} 缺少 packages/$p/Makefile"
      NEW_PKG_FAIL=1
    fi
  done
  if [ ! -f "$PKG_DIR/xxeasymesh/src/xxeasymeshd" ]; then
    echo "::error::xxeasymesh/src/xxeasymeshd 缺失，XxEasyMesh 无法编入"
    NEW_PKG_FAIL=1
  fi
else
  echo "::error::qwe-qaq/Actions-OpenWrt-AN758X 拉取失败，XxEasyMesh 不可用"
  NEW_PKG_FAIL=1
fi
rm -rf "$XX_TMP"

# ---- Lucky：sirpdboy/luci-app-lucky（luci-app-lucky 界面 + lucky 核心）----
LUCK_TMP="$(mktemp -d)/lucky"
if git clone --depth 1 -b main https://github.com/sirpdboy/luci-app-lucky.git "$LUCK_TMP" >/dev/null 2>&1; then
  LUCK_SHA="$(git -C "$LUCK_TMP" rev-parse --short HEAD 2>/dev/null || echo unknown)"
  for p in lucky luci-app-lucky; do
    if [ -f "$LUCK_TMP/$p/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -a "$LUCK_TMP/$p" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (sirpdboy/luci-app-lucky@${LUCK_SHA})"
    else
      echo "::error::sirpdboy/luci-app-lucky@${LUCK_SHA} 缺少 $p/Makefile"
      NEW_PKG_FAIL=1
    fi
  done
else
  echo "::error::sirpdboy/luci-app-lucky 拉取失败，Lucky 不可用"
  NEW_PKG_FAIL=1
fi
rm -rf "$LUCK_TMP"

# ---- mosdns：sbwml/luci-app-mosdns v5（只取 luci-app-mosdns + geo2txt；mosdns 本体用 feeds 的 5.3.3）----
MD_TMP="$(mktemp -d)/mosdns"
if git clone --depth 1 -b v5 https://github.com/sbwml/luci-app-mosdns.git "$MD_TMP" >/dev/null 2>&1; then
  MD_SHA="$(git -C "$MD_TMP" rev-parse --short HEAD 2>/dev/null || echo unknown)"
  for p in luci-app-mosdns geo2txt; do
    if [ -f "$MD_TMP/$p/Makefile" ]; then
      rm -rf "$PKG_DIR/$p"
      cp -a "$MD_TMP/$p" "$PKG_DIR/$p"
      echo "✅ $p -> $PKG_DIR/$p (sbwml/luci-app-mosdns@${MD_SHA})"
    else
      echo "::error::sbwml/luci-app-mosdns@${MD_SHA} 缺少 $p/Makefile"
      NEW_PKG_FAIL=1
    fi
  done
else
  echo "::error::sbwml/luci-app-mosdns (v5) 拉取失败，mosdns 界面不可用"
  NEW_PKG_FAIL=1
fi
rm -rf "$MD_TMP"

if [ "$NEW_PKG_FAIL" -ne 0 ]; then
  echo "::error::本次新增插件拉取失败（xxeasymesh / lucky / mosdns），中止构建"
  exit 1
fi

echo "diy-part1.sh 完成"
