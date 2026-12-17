# AN7581-ME — 全机型 AN7581 PON 固件整合编译仓库

> 目标芯片：**Airoha AN7581（Taurus 系列光猫 SoC，ARM64 Cortex-A53）**
>
> 基线：**ImmortalWrt / Linux 6.18**（源码来自社区主线）· 本仓库**不存放源码**，只放配置、脚本与编译流程，通过 GitHub Actions 云端一键编译。
> 软件集与 [`RTL9617C-ME`](https://github.com/squallmp5-maker/RTL9617C-ME) 对齐，并**额外编入 Docker**。

---

## 1. 这个仓库解决什么问题

AN7581 平台的社区固件修复集中在 `wuziwei/ponwrt-AN7581`（内置 pbs05/ponwrt 底座）这一条活跃主线上。本仓库沿用 RTL9617C-ME 的"整合编译仓库"思路：

- **稳定优先**：基线为 `wuziwei/ponwrt-AN7581` master（Linux 6.18 LTS）。它持续合并上游 `pbs05/ponwrt` 与社区 PR（WED/NPU、XG-PON、PPE 流卸载、IPTV、AES 加密等修复），每次编译 `git clone --depth=1` 拉取**最新提交**，上游一有新修复下次编译自动纳入。
- **一次出全部机型**：上游以 `CONFIG_TARGET_MULTI_PROFILE=y` + `CONFIG_TARGET_PER_DEVICE_ROOTFS=y` 自动生成**全部 12 款 AN7581 PON 机型** `-squashfs-sysupgrade.itb` / `-initramfs-recovery.itb` / `.manifest`。
- **对齐 RTL9617C-ME 的软件集** + **Docker**（见第 4、5 节）。
- **修复/来源可追溯**：逐项记录在 [`FIXES.md`](FIXES.md)。

---

## 2. 支持的机型（12 款 AN7581 PON）

| 厂商 | 型号 | 设备/Profile | 硬件概况 |
|---|---|---|---|
| FiberHome | HG5585F-CT（电信版） | `fiberhome_hg5585f-ct` | AN7581 + MT7916D Wi-Fi 6 + 2.5G + USB（上游主力实机验证机型） |
| FiberHome | HG5585F-CU（联通版） | `fiberhome_hg5585f-cu` | AN7581 + MT7916D Wi-Fi 6 + USB |
| FiberHome | HG5382A | `fiberhome_hg5382a` | AN7581 + 2.5G 有线光猫 |
| FiberHome | AN4475-G2 | `fiberhome_an4475-g2` | AN7581 + 10G xPON / FTTR 平台 |
| ZNXT | ZN504XG-D | `znxt_zn504xg-d` | AN7581 + EN8811H 2.5G 纯有线光猫 |
| ZNXT | ZN515XG-D | `znxt_zn515xg-d` | AN7581 + MT7916D Wi-Fi 6 + 2.5G + USB |
| H3C | HM2004-DU | `h3c_hm2004-du` | AN7581 + MT7916D Wi-Fi 6 + 2.5G + USB |
| Gemtek | XG2010G | `gemtek_xg2010g` | AN7581 + 2.5G / 10G 有线光猫 |
| Nokia | XG-040G-MD (UBI) | `nokia_xg-040g-md-ubi` | AN7581 + 2.5G + USB 光猫 |
| Nokia | XG-040G-MD (UBI-USB-SFP) | `nokia_xg-040g-md-ubi-usb-sfp` | AN7581 + USB-SFP 变体 |
| Nokia | XG-040G-TF (UBI) | `nokia_xg-040g-tf-ubi` | AN7581 有线光猫 |
| Unionman | UNG00A | `unionman_ung00a` | AN7581 + 2.5G 有线光猫 |

> 上游刻意关闭了 3 款无 PON 的海外路由器（`quantum_q1000k-ubi`、`gemtek_w1700k-ubi`、`nokia_valyrian`），本仓库保持关闭。

---

## 3. 源码与 feed 来源

| 来源 | 地址 | 说明 |
|---|---|---|
| 主源码（基线） | [`wuziwei/ponwrt-AN7581`](https://github.com/wuziwei/ponwrt-AN7581) | `master`；Linux 6.18，全 12 款机型，含大量驱动/稳定性修复 |
| 上游源头 | [`pbs05/ponwrt`](https://github.com/pbs05/ponwrt) | AN7581/AN7583 驱动基础（`wuziwei/ponwrt-AN7581` 为其 GitHub fork，直接继承） |
| 同源 fork（已并入基线） | [`qwe-qaq/ponwrt`](https://github.com/qwe-qaq/ponwrt) | `pbs05/ponwrt` 的并行 fork；其 AN4475-G2、HM2004-DU/FTTR、MT7916 WED/NPU 与 fullcone 等改动已并入基线 `wuziwei/ponwrt-AN7581`，无需单独引入 |
| 官方 feeds | `immortalwrt/packages`、`immortalwrt/luci`、`openwrt/routing`、`openwrt/telephony`、`openwrt/video` | 由上游 `feeds.conf.default` 提供 |
| PON 驱动/用户态 | `pbs05/openwrt-pon-drivers`、`pbs05/openwrt-pon-userspace` | PON MAC/OLT 兼容 |
| 第三方软件包 | [`kenzok8/small-package`](https://github.com/kenzok8/small-package) | EasyTier（`easytier`/`easytier-noweb`/`luci-app-easytier`）、`ddnsto`/`luci-app-ddnsto` |
| 第三方软件包 | [`FUjr/QModem`](https://github.com/FUjr/QModem) | QModem 蜂窝模组管理（本地 feed 索引） |
| 编译模板参考 | `luxinxin0378-create/rtl9617c-youhua`、`Q3Qiii` 等 | 脚本与缓存结构沿用 RTL9617C-ME 的工程做法 |

PassWall、OpenClash、ddns-go、luci-app-dockerman 等由 ImmortalWrt feeds 直接提供，无需额外拉取。

---

## 4. 软件集（与 RTL9617C-ME 对齐）

| 类别 | 内容 |
|---|---|
| 代理界面 | PassWall（含 Xray 核心）+ OpenClash 界面；其余代理核心显式关闭控制体积 |
| 组网 / 远程 | WireGuard（kmod + tools + LuCI）、EasyTier（kenzok8）、ddns-go、ddnsto |
| 蜂窝 / 模组 | QModem（含 `luci-app-qmodem-next`，默认 generic-qmi-wwan） |
| 系统监控 | autocore、htop、iperf3、ethtool |
| 主题 | Argon（已安装可切换；**默认主题仍为上游 MaoFan**，不覆盖上游默认） |
| 网络工具 | kmod-nf-flow、kmod-nft-offload、kmod-tun、ip-full、curl、mtr-nojson、iw、wget-ssl |
| 本地化 | 简体中文（`LUCI_LANG_zh_Hans`）、时区 CST-8 / NTP 阿里+谷歌（编译期固化） |
| **Docker** | `dockerd` + `docker` CLI + `luci-app-dockerman`（详见下节） |
| 上游自带 | honk eBPF 透明代理、hqos、airoha-npu 看板、MaoFan 仪表盘、rtp2httpd、tempinfo/cpuusage 等一律保留 |

> 与 RTL9617C-ME 的差异：**去掉了 RTL9617C 硬件专属包**（`luci-app-rtl9617c-qos-v2`、`-pe`、`-pon`、`-fxs`、`kmod-rtl9617c-fxs`、`rtl9617c-fxs-tools`、`kmod-sound-core`），它们在 AN7581 上不存在/无意义。

---

## 5. Docker 支持说明（重要）

**已静态核实的内核事实**：上游 `configs/an7581.config` 已启用
`KERNEL_NAMESPACES` 及 `NET_NS / PID_NS / IPC_NS / UTS_NS / USER_NS / TIME_NS`、
`KERNEL_CGROUPS`、`MEMCG`、`KEYS`、`POSIX_MQUEUE`、`SECCOMP`；
`CONFIG_OVERLAY_FS=y`、`CONFIG_VETH=y`。因此 AN7581 具备运行 Docker 的内核基础。

`configs/docker.config` 在此基础上补充：

- 包：`dockerd`、`docker`、`luci-app-dockerman`（自动带入 `containerd`、`runc`、`tini`、`libseccomp`）
- 内核 cgroup 子项：`CGROUP_DEVICE`、`CGROUP_FREEZER`、`NET_CLS_CGROUP`、`CGROUP_NET_PRIO`
- 网络模块：`kmod-br-netfilter`、`kmod-nf-ipvs`、`kmod-ipt-core`、`kmod-ipt-nat`、`kmod-ipt-nat6`、`kmod-ipt-physdev`、`iptables-mod-extra`、`iptables-nft`、`ip6tables-nft`、`kmod-dummy`、`kmod-macvlan`、`kmod-veth`
- `configs/docker-kernel.config`：对无 `CONFIG_KERNEL_*` 符号的项（`CONFIG_BRIDGE_NETFILTER=y`、`CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y`）直接写入 `target/linux/airoha/an7581/config-6.18`（双保险）

### 使用前必须知道的两个限制

1. **内存**：AN7581 光猫多数为 **512 MB RAM**（上游 README 的"512MB 内存工程"即围绕此）。Docker 守护进程常驻几十 MB，建议容器设置内存上限，并用上游已带的 `zram-swap` 做缓冲；不要同时跑多个重型容器。
2. **闪存**：机型均为 UBI NAND（约 128 MB 级），装不下 Docker 镜像。**务必外挂 USB 存储**，并把 Docker data-root 指到外挂盘：
   ```sh
   uci set dockerd.globals.data_root='/mnt/usb/docker'
   uci commit dockerd
   /etc/init.d/dockerd restart
   ```
   （若看不到外挂盘，先装 `kmod-usb-storage` / `kmod-fs-ext4` / `block-mount`；上游已带部分 USB 存储包。）

### 开关

手动触发工作流时 `with_docker` 选 `false` 可编不含 Docker 的精简固件（去掉上述所有 Docker 包与内核补丁）。

---

## 6. 目录结构

```
.
├── .github/workflows/build.yml        # 云编译：拉上游→套配置→编 12 机型→发 Release
├── configs/
│   ├── common.config                  # 软件集（对齐 RTL9617C-ME）
│   ├── docker.config                  # Docker 包与内核选项
│   ├── docker-kernel.config           # 无 KERNEL_* 符号的内核项（BRIDGE_NETFILTER 等）
│   └── ucode/mac80211.uc              # 默认 SSID 按型号命名 + 国家码 CN（编译期固化）
├── scripts/
│   ├── diy-part1.sh                   # 拉 kenzok8（easytier/ddnsto）与 QModem
│   ├── diy-part2.sh                   # 时区/NTP、SSID、版本信息固化
│   ├── prepare-config.sh              # 合并上游 config + 本仓库 config + 内核补丁
│   └── defconfig.sh                   # make defconfig + 校验机型/关键包/Docker
├── patches/optional/                  # 可选补丁（默认关）
├── FIXES.md                           # 来源与新增清单
└── README.md                          # 本文件
```

---

## 7. 如何编译

1. 打开仓库 **Actions** 页，左侧选 **Build AN7581 All PON Models**。
2. 点 **Run workflow**，按需选择：
   - `with_docker`：默认 `true`
   - `cache_mode`：默认 `使用缓存`（首次冷编约 1–2 小时，命中缓存显著缩短）
   - `upload_release`：默认 `true`
   - `apply_optional_patches`：默认 `false`
3. 完成后到 **Releases**（或本次运行页面底部 Artifacts）下载全部 12 款机型固件。

**自动触发**：修改 `configs/`、`scripts/`、`patches/` 或工作流本身并 push 会自动编译；每周日 18:00（UTC+8）定时全量编译一次。由于基线由每次 `git clone` 拉取，**上游一有新提交，下一次编译自动纳入**。

### 本地编译（可选）

```bash
git clone https://github.com/squallmp5-maker/AN7581-ME.git
git clone -b master --depth 1 https://github.com/wuziwei/ponwrt-AN7581.git openwrt
cd openwrt

./scripts/feeds update -a && ./scripts/feeds install -a
bash ./scripts/customize.sh

export GITHUB_WORKSPACE="$(cd ../AN7581-ME && pwd)"
export BUILD_DIR="$PWD"
bash "$GITHUB_WORKSPACE/scripts/diy-part1.sh"

# 索引本地 QModem feed
if [ -d package/custom/qmodem-feed/application/qmodem ]; then
  echo "src-link qmodem-local $(pwd)/package/custom/qmodem-feed" >> feeds.conf.default
  ./scripts/feeds update qmodem-local && ./scripts/feeds install -a -p qmodem-local
fi

bash "$GITHUB_WORKSPACE/scripts/prepare-config.sh"
bash "$GITHUB_WORKSPACE/scripts/defconfig.sh" "$PWD"
make download -j"$(nproc)"
make -j"$(nproc)" || make -j1 V=s
# 产物在 bin/targets/airoha/an7581/
```

---

## 8. 刷机前必读（重要）

- **第三方固件有变砖风险**。刷机前必须备份原厂分区（尤其 PON/光模块校准、WiFi EEPROM/`factory`），并核对固件文件名与你的机型完全一致；不同型号固件**不可互刷**。
- 优先保留配置升级：`sysupgrade -T <image.itb>` 校验后执行 `/sbin/sysupgrade <image.itb>`（不加 `-n`）；救砖用对应机型的 `-initramfs-recovery.itb`。
- 上游 README 明确：**只有 FiberHome HG5585F-CT 有主力实机验证**，其余机型为同批出包，首次刷机建议先备好 TTL/U-Boot 救砖手段。
- 启用 Docker 的机器务必外挂 USB 存储再拉镜像，避免写满 UBI 分区。

---

## 9. 致谢与许可

修复与代码来自 `wuziwei`、`pbs05`、`Enceka`、`excelwang`、`shb110119`、`yomiel-s`、`LazuliKao/qwe-qaq`、`huladabang`、`OpenONU`、`ztb666ai`、`luxinxin0378-create` 等社区开发者；第三方包来自 ImmortalWrt、kenzok8、FUjr 等。源码遵循 **GPL-2.0**。本仓库仅做配置整合与编译自动化，完整来源见 [`FIXES.md`](FIXES.md)。
