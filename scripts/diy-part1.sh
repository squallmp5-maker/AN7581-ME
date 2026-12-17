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

echo "diy-part1.sh 完成"
