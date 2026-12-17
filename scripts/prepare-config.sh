#!/usr/bin/env bash
# prepare-config.sh — 合成 AN7581-ME 的 .config
#  1) 上游 an7581.config (全量基线) + release.config (发布包集合) + 本仓库 common.config
#     (+ docker.config，当 WITH_DOCKER=true)
#  2) 上游工作流同样的 BTF/KPROBES 内核选项
#  3) 可选补丁（APPLY_OPTIONAL_PATCHES=true）
#  4) Docker 需要的额外内核选项（追加到 target/linux/airoha/an7581/config-6.18）
#  5) 缓存模式处理（非"不使用缓存"时启用 CCACHE）
# 必须在 feeds update/install、customize.sh、diy-part1.sh 之后运行。
# 注意：本脚本只写 .config，不运行 make defconfig；defconfig.sh 负责 defconfig + 校验。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${BUILD_DIR:-$ROOT/openwrt}"
WITH_DOCKER="${WITH_DOCKER:-true}"
CACHE_MODE="${CACHE_MODE:-使用缓存}"
APPLY_OPTIONAL_PATCHES="${APPLY_OPTIONAL_PATCHES:-false}"

[ -d "$SRC" ] || { echo "::error::源码目录不存在: $SRC"; exit 1; }
[ -f "$SRC/configs/an7581.config" ] || { echo "::error::缺少上游 configs/an7581.config"; exit 1; }
[ -f "$SRC/configs/release.config" ] || { echo "::error::缺少上游 configs/release.config"; exit 1; }
[ -f "$ROOT/configs/common.config" ] || { echo "::error::缺少 configs/common.config"; exit 1; }

cd "$SRC"

# 1. 合成 .config
CONFIGS=( "$SRC/configs/an7581.config" "$SRC/configs/release.config" "$ROOT/configs/common.config" )
if [ "$WITH_DOCKER" = "true" ] && [ -f "$ROOT/configs/docker.config" ]; then
  CONFIGS+=( "$ROOT/configs/docker.config" )
fi
# kconfig.pl 的 '+' 是二元前缀运算符（一次仅接受 2 个文件）；
# 直接传 3+ 个文件会触发 die "Parse error"（退出码 255）。
# 因此逐级两两合并：后一个文件覆盖前一个。
cp -f "${CONFIGS[0]}" .config
for cfg in "${CONFIGS[@]:1}"; do
  ./scripts/kconfig.pl + .config "$cfg" > .config.merge
  mv -f .config.merge .config
done
echo "kconfig 合并完成: ${#CONFIGS[@]} 个配置文件 (WITH_DOCKER=$WITH_DOCKER)"

# 1.5 机型筛选：TARGET_DEVICE 默认只编译 fiberhome_hg5585f-cu（联通版）；填 all 保留上游全部机型
TARGET_DEVICE="${TARGET_DEVICE:-fiberhome_hg5585f-cu}"
if [ "$TARGET_DEVICE" != "all" ]; then
  # PER_DEVICE_ROOTFS 模式以 CONFIG_TARGET_DEVICE_* 为准：先全部取消，再只选回目标机型
  sed -i -E 's/^CONFIG_TARGET_DEVICE_(airoha_an7581_DEVICE_.*)=y$/# CONFIG_TARGET_DEVICE_\1 is not set/' .config
  if ! grep -q "^# CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_${TARGET_DEVICE} is not set$" .config; then
    echo "::error::未知机型 TARGET_DEVICE=${TARGET_DEVICE}（上游 an7581.config 无此设备）"
    exit 1
  fi
  sed -i "s/^# CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_${TARGET_DEVICE} is not set$/CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_${TARGET_DEVICE}=y/" .config
  echo "机型筛选完成: 仅编译 ${TARGET_DEVICE}（其余机型已取消选中）"
fi

# 2. 上游工作流附加的 BTF/KPROBES 内核选项（保持与上游一致）
sed -i '/^CONFIG_KERNEL_DEBUG_INFO_REDUCED=/d' .config
cat >> .config <<'EOF'
CONFIG_KERNEL_DEBUG_INFO=y
# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set
CONFIG_KERNEL_DEBUG_INFO_BTF=y
CONFIG_KERNEL_DEBUG_INFO_BTF_MODULES=y
CONFIG_KERNEL_MODULE_ALLOW_BTF_MISMATCH=y
CONFIG_KERNEL_KPROBES=y
CONFIG_KERNEL_BPF_EVENTS=y
EOF

# 3. 可选补丁（默认关闭）
if [ "$APPLY_OPTIONAL_PATCHES" = "true" ]; then
  shopt -s nullglob
  for p in "$ROOT"/patches/optional/*.patch; do
    echo "应用可选补丁: $(basename "$p")"
    if git apply --check "$p" 2>/dev/null; then
      git apply "$p"
    elif patch -p1 --dry-run --forward < "$p" >/dev/null 2>&1; then
      patch -p1 --forward < "$p"
    else
      echo "::warning::可选补丁无法干净应用，跳过: $(basename "$p")"
    fi
  done
fi

# 4. Docker 需要的额外内核选项（无 CONFIG_KERNEL_* 符号的项）
if [ "$WITH_DOCKER" = "true" ] && [ -f "$ROOT/configs/docker-kernel.config" ]; then
  KCFG="target/linux/airoha/an7581/config-6.18"
  if [ -f "$KCFG" ]; then
    while IFS= read -r line; do
      case "$line" in
        \#*|"") continue ;;
      esac
      k="${line%%=*}"
      sed -i -e "\|^${k}=|d" -e "\|^# ${k} is not set\$|d" "$KCFG"
      echo "$line" >> "$KCFG"
    done < "$ROOT/configs/docker-kernel.config"
    echo "✅ Docker 内核选项已追加到 $KCFG"
  else
    echo "::warning::未找到 $KCFG，跳过内核选项追加（仍依赖 kmod-br-netfilter 等包自动 select）"
  fi
fi

# 5. 缓存模式：非"不使用缓存"时启用 ccache/devel（与上游工作流一致）
if [ "$CACHE_MODE" != "不使用缓存" ]; then
  sed -i '/^CONFIG_DEVEL=/d; /^CONFIG_CCACHE=/d' .config
  printf 'CONFIG_DEVEL=y\nCONFIG_CCACHE=y\n' >> .config
fi

echo "配置已写入 $SRC/.config (WITH_DOCKER=$WITH_DOCKER, CACHE_MODE=$CACHE_MODE)"
