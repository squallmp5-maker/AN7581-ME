#!/usr/bin/env bash
# defconfig.sh — 运行 make defconfig 并校验 AN7581-ME 配置
# 用法：bash defconfig.sh <源码目录>
set -euo pipefail

SRC="${1:-$(pwd)}"
cd "$SRC"

# 先执行默认值固化（时区 / SSID / 版本）
if [ -n "${GITHUB_WORKSPACE:-}" ] && [ -f "$GITHUB_WORKSPACE/scripts/diy-part2.sh" ]; then
  bash "$GITHUB_WORKSPACE/scripts/diy-part2.sh"
fi

make defconfig

grep -q '^CONFIG_TARGET_airoha=y' .config || { echo "::error::未选中 CONFIG_TARGET_airoha"; exit 1; }
grep -q '^CONFIG_TARGET_airoha_an7581=y' .config || { echo "::error::未选中 CONFIG_TARGET_airoha_an7581"; exit 1; }
grep -q '^CONFIG_TARGET_MULTI_PROFILE=y' .config || { echo "::error::CONFIG_TARGET_MULTI_PROFILE 未启用"; exit 1; }
grep -q '^CONFIG_TARGET_PER_DEVICE_ROOTFS=y' .config || { echo "::error::CONFIG_TARGET_PER_DEVICE_ROOTFS 未启用"; exit 1; }

# 机型数量：默认只编 TARGET_DEVICE 指定的单机型；TARGET_DEVICE=all 时校验上游全机型
TARGET_DEVICE="${TARGET_DEVICE:-fiberhome_hg5585f-cu}"
N=$(grep -c '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_.*=y$' .config || true)
echo "已选机型数量: $N (TARGET_DEVICE=$TARGET_DEVICE)"
if [ "$TARGET_DEVICE" = "all" ]; then
  if [ "$N" -lt 10 ]; then
    echo "::error::机型数量异常（$N 个），应接近 12 款"
    grep '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_' .config || true
    exit 1
  fi
  grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_fiberhome_hg5585f-ct=y$' .config || \
    echo "::warning::主力机型 fiberhome_hg5585f-ct 未被选中"
  grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_fiberhome_hg5585f-cu=y$' .config || \
    echo "::warning::fiberhome_hg5585f-cu 未被选中"
else
  if [ "$N" -ne 1 ] || ! grep -q "^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_${TARGET_DEVICE}=y$" .config; then
    echo "::error::单机型校验失败：期望仅 CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_${TARGET_DEVICE}=y，实际 $N 款被选中"
    grep '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_.*=y$' .config || true
    exit 1
  fi
fi

# 简体中文
grep -q '^CONFIG_LUCI_LANG_zh_Hans=y' .config || \
  echo "::warning::简体中文语言未启用（缺少 CONFIG_LUCI_LANG_zh_Hans=y）"

# 关键软件（与 RTL9617C-ME 同款软件集）
for p in luci-app-passwall luci-app-openclash easytier luci-app-easytier \
         kmod-wireguard wireguard-tools \
         luci-proto-wireguard ddns-go luci-app-ddns-go ddnsto luci-app-ddnsto \
         luci-theme-argon htop; do
  if ! grep -q "^CONFIG_PACKAGE_${p}=y" .config; then
    echo "::warning::关键包 ${p} 未在最终 .config 中启用（依赖不满足或 feed 未索引）"
  fi
done

# 本次新增：XxEasyMesh / Lucky / mosdns 必须进最终固件（缺一即硬失败，避免被 defconfig 静默剔除）
MISSING_NEW=""
for p in xxeasymesh luci-app-xxeasymesh lucky luci-app-lucky mosdns luci-app-mosdns geo2txt; do
  grep -q "^CONFIG_PACKAGE_${p}=y" .config || MISSING_NEW="$MISSING_NEW $p"
done
if [ -n "$MISSING_NEW" ]; then
  echo "::error::本次要求新增的软件包未启用（拉取失败/依赖不满足/未进索引）:$MISSING_NEW"
  exit 1
fi
echo "XxEasyMesh / Lucky / mosdns 配置校验通过"

# PassWall 只应保留 Xray
grep -q '^CONFIG_PACKAGE_luci-app-passwall_INCLUDE_Xray=y' .config && \
  echo "PassWall 内置 Xray 校验通过" || \
  echo "::warning::PassWall INCLUDE_Xray 未启用"
for s in SingBox Shadowsocks_Rust_Client V2ray_Plugin SmartDNS Haproxy; do
  if grep -q "^CONFIG_PACKAGE_luci-app-passwall_INCLUDE_${s}=y" .config; then
    echo "::warning::PassWall 核心 ${s} 被意外选中，固件体积将增大"
  fi
done

# Docker（默认启用）
if [ "${WITH_DOCKER:-true}" = "true" ]; then
  for p in dockerd docker luci-app-dockerman containerd runc tini; do
    grep -q "^CONFIG_PACKAGE_${p}=y" .config || \
      echo "::warning::Docker 包 ${p} 未启用（依赖不满足）"
  done
  grep -q '^CONFIG_KERNEL_NAMESPACES=y' .config || { echo "::error::KERNEL_NAMESPACES 未启用，Docker 无法运行"; exit 1; }
  grep -q '^CONFIG_KERNEL_CGROUPS=y' .config || { echo "::error::KERNEL_CGROUPS 未启用，Docker 无法运行"; exit 1; }
  grep -q '^CONFIG_PACKAGE_kmod-br-netfilter=y' .config || \
    echo "::warning::kmod-br-netfilter 未启用，Docker 桥接网络可能异常"
  echo "Docker 配置校验完成 (WITH_DOCKER=true)"
fi

echo "defconfig 校验完成"
