# 修复与来源清单（AN7581-ME）

本文件记录"集合所有人的修复"的具体构成。基线为 [`wuziwei/ponwrt-AN7581`](https://github.com/wuziwei/ponwrt-AN7581) `master`（ImmortalWrt / Linux 6.18，内置 `pbs05/ponwrt` 底座），该主线持续吸收社区 PR 与作者修复。每次编译 `git clone --depth=1 master` 拉取最新提交，下列已合并修复**自动纳入**，无需手工打补丁。

> 上游修复全景见 `wuziwei/ponwrt-AN7581` README；下表为撰写时的分类摘录，详细补丁编号/commit 以上游仓库为准。

---

## A. 已合并进上游主线、随编译自动纳入的修复

### A1. Wi-Fi 6 硬件卸载与稳定性（WED / MT7916 / 98K NPU）
| 修复/特性 | 来源 | 作用 |
|---|---|---|
| WED v1 TX 卸载 + MT7916 98K NPU 双核 RX 快路径 | wuziwei / OpenONU / Enceka | 吞吐提升、降低 CPU 占用 |
| Rekey 不清 BA 窗口修复（`139` 补丁，含 `mt7915_npu_is_98k`） | wuziwei / pbs05 PR | 修复 GTK 重协商后"满格假死/断流" |
| L1/L2 SER 全链路自愈、`txfree_tbit`、`pipeline_order` 访存排序 | Enceka / excelwang / wuziwei | 修复 NPU 退役、WED 卡死、RX 交接异常 |
| 四核零撞核中断亲和 + `hostapd` OOM 保护 | wuziwei | 512MB 内存下长稳 |
| EEPROM 自动校准（`10-mt7916-an-eeprom`）与白名单机型隔离 | wuziwei | 免配置校准、不误伤其它型号 |

### A2. XG-PON / OLT 兼容与认证参数守护
| 修复/特性 | 来源 | 作用 |
|---|---|---|
| XG-PON O5 态 `RX MBI FIFO overrun` 自动 `restart_mac`（`patches/05`） | wuziwei（Issue #17） | 断流自愈，60s 冷却 |
| EN7572 激光冷启防抖（`patches/01`） | NNdroid / oenhu | 避免冷机注册失败 |
| LOID 24 字节补零方向 / Wire Bytes 展示（`patches/02`） | NNdroid / oenhu | OLT 认证兼容 |
| CTC OAM 保留全部 VLAN 实例（`patches/07`，PR #14） | shb110119 / wuziwei | 解决多业务 VLAN 被丢弃 |
| 华为 OLT 私有 OMCI ME / ANI-G（`patches/08`，PR #17） | yomiel-s / wuziwei | 兼容华为 OLT |
| `backup-fiberhome-pon.sh` / `restore-fiberhome-pon.sh` 认证参数守护 | wuziwei | 升级不丢 `/etc/config/pon` |

### A3. 以太网 / PPE / 硬件流卸载
| 修复/特性 | 来源 | 作用 |
|---|---|---|
| `eth0` `NETIF_F_RXCSUM` 误杀修复 + 默认 `rx off`（`952`） | wuziwei | 消除 GDM_TCP_CKSUM_MASK 丢合法 LAN TCP 帧 |
| 分片 RX 续描述符修复（`953`） | OpenONU | 防止静默丢包 |
| `en7581_pci_disable()` 原子睡眠修复（`609-03`） | OpenONU | 修复 CCF 原子上下文问题 |
| AN7581 E2 芯片 PCS 手动 RX 校准（`745`）、MT7530 前释放 PHY 复位（`746`） | OpenONU / excelwang | 冷启/多机型兼容 |
| 无 MAC 分区共享随机 OUI（`998-08`） | OpenONU | 避免 `-EINVAL` 禁用转发 |
| UDP GRO fraglist DSCP/ECN/TTL 保留（`940-05`，PR #74）、PCS 错误传播与 2.5G 失锁恢复（`998-05/06`，PR #68） | excelwang | 网络栈稳定性 |
| 跨入向口 L2 碰撞防护回退软件桥（`998-07`） | OpenONU / wuziwei | 漫游场景防撞表 |
| `firewall4` 003–006 补丁（TUN 排除、组播、白名单、macvlan 流表） | wuziwei | PPPoE/重拨后硬件卸载持续生效 |
| 剔除 EIP-93 负优化 + 开启 ARM64 NEON 位切片 AES | wuziwei / ztb666ai | 释放 CPU 算力 |
| `kmod-regulator-userspace-consumer` USB 供电兜底 | ztb666ai / wuziwei | 防 regulator 清理阶段 USB 断电 |

### A4. IPTV 1302 与多播代理
| 修复/特性 | 来源 | 作用 |
|---|---|---|
| 组播口关闭学习 + 静态 FDB（`patches/03`） | wuziwei | 根治 Error 1302 |
| `br-iptv` 网桥 + `rtp2httpd` 4MB UDP 缓冲 | wuziwei | 开箱即用的组播代理 |

### A5. LuCI 与运维观测
| 修复/特性 | 来源 | 作用 |
|---|---|---|
| MaoFan v1.3.0 主题/仪表盘（含零正则 conntrack 快路径 `patches/06`） | huladabang / wuziwei | 默认主题与实时监控 |
| `luci-app-airoha-npu`、`tempinfo` 三温、`cpuusage` 四核占用 | ztb666ai / wuziwei | AN7581 硬件观测 |
| **`luci-app-airoha-npu` 升级为 Enceka 改进版 v1.4.0**（替换上游内置 v1.0.1） | Enceka | 多板卡自适应 NPU/CPU/Frame Engine/PPE 实时驾驶舱、中文界面；由 `diy-part1.sh` 拉取并替换 `package/luci-app-airoha-npu` |
| 刷机断连等待修复（`patches/04`） | wuziwei | 保留配置较大时不过早刷新 |
| Rust `download-ci-llvm=false` + host LLVM 目标裁剪 `AArch64;X86` | OpenONU / wuziwei | 避免 404、冷编提速约 75% |

---

## B. 本仓库新增（不改上游源码，通过配置叠加）

| 内容 | 来源 | 本仓库实现 | 说明 |
|---|---|---|---|
| 软件集对齐 RTL9617C-ME | 本仓库 | `configs/common.config` | PassWall/OpenClash 界面、ddns-go、ddnsto、WireGuard、EasyTier、Argon、htop、iperf3、ethtool 等；默认主题保留上游 MaoFan（QModem 按用户要求不纳入） |

| EasyTier | `kenzok8/small-package` | `diy-part1.sh` + `common.config` | 用户态 Rust 预编译二进制，依赖 `kmod-tun` |
| ddnsto | `kenzok8/small-package` | `diy-part1.sh` + `common.config` | 内网穿透（官方 feed 无） |
| **Docker CE** | ImmortalWrt `packages/utils/dockerd` 等 | `configs/docker.config` + `configs/docker-kernel.config` + `prepare-config.sh` | `dockerd` + `docker` CLI + `luci-app-dockerman`；补 `CGROUP_DEVICE/FREEZER/NET_CLS_CGROUP/CGROUP_NET_PRIO`、`kmod-br-netfilter` 等；`BRIDGE_NETFILTER` 写入 target 内核配置 |
| 时区 CST-8 / NTP 阿里+谷歌 | 沿用 RTL9617C-ME 做法 | `scripts/diy-part2.sh` | 编译期固化到 `config_generate`，不影响 LED 生成 |
| 默认 SSID 按型号 + 国家码 CN | 沿用 RTL9617C-ME 做法 | `configs/ucode/mac80211.uc` + `diy-part2.sh` | 默认 `AN7581_2.4G/_5G`，国家码 CN |
| 缓存与构建流程 | 上游 `build-zn504.yml` + RTL9617C-ME | `.github/workflows/build.yml` | ccache + host/tool 工具链缓存 + 旧缓存轮转；push/定时/手动触发 |

---

## C. 未纳入或需注意的项

| 项 | 说明 |
|---|---|
| RTL9617C 硬件专属包 | `luci-app-rtl9617c-qos-v2/pe/pon/fxs`、`kmod-rtl9617c-fxs` 等在 AN7581 上不存在，已从 RTL9617C-ME 软件集中剔除 |
| QModem（第三方蜂窝模组管理） | 按用户要求不纳入；相关 config、`diy-part1.sh` 拉取与 workflow 本地 feed 索引均已删除 |
| 3 款非 PON 路由器 | `quantum_q1000k-ubi`、`gemtek_w1700k-ubi`、`nokia_valyrian` 被上游刻意关闭，保持关闭 |
| Docker 资源限制 | 多数机型 512MB RAM + 128MB 级 UBI 闪存；镜像必须外挂 USB 存储，容器需限内存（详见 README 第 5 节） |
| 上游未实机验证的机型 | 上游 README 明确仅 HG5585F-CT 为主力实机验证，其余 11 款同批出包未实测 |
| 可选补丁 | `patches/optional/` 当前为空；默认关闭，按需启用 |

---

## D. 主要贡献来源

- [`wuziwei/ponwrt-AN7581`](https://github.com/wuziwei/ponwrt-AN7581)（基线）、[`pbs05/ponwrt`](https://github.com/pbs05/ponwrt)（上游底座，基线为其 fork）
- [`qwe-qaq/ponwrt`](https://github.com/qwe-qaq/ponwrt)：同为 `pbs05/ponwrt` 的 fork；其提交（`22661e0` HM2004-DU fttr0 MAC、`09c57c2` AN4475-G2 支持、`84139d7` HM2004-DU DTS 拆分/no-fttr、`49b6ce8` MT7916 WED/NPU 与 fullcone 修复等）已并入基线历史，随编译自动纳入
- 社区 PR/作者：`Enceka`、`excelwang`、`shb110119`、`yomiel-s`、`LazuliKao/qwe-qaq`、`huladabang`、`ztb666ai`、`NNdroid`、`oenhu`、`1018ji`、`legna05`、`OpenONU` 等
- 第三方包：`kenzok8/small-package`、[`Enceka/luci-app-airoha-npu`](https://github.com/Enceka/luci-app-airoha-npu)、ImmortalWrt `packages/luci`
- 编译模板与软件集：`squallmp5-maker/RTL9617C-ME`、`luxinxin0378-create/rtl9617c-youhua`
