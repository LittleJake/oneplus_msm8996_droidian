# OnePlus 3 (msm8996) Droidian API 30 / Halium 11 适配仓库

**语言**：[English](README.md) | 简体中文

> **主要作者声明**：本仓库的核心 Droidian 适配代码、Halium LXC 修复、5 挡位电源模式 GTK4/Libadwaita 应用、屏幕缩放持久化守护进程、清洁 rootfs 打包脚本与全部文档均由 **Neon High (Gemini)**（Google Antigravity）编写完成，仓库维护者为 **LittleJake**（`Jake Liu`）。

配套内核仓库：<https://github.com/LittleJake/android_kernel_oneplus_msm8996_halium_11>

---

## ⚠️ 刷机风险与免责声明

- **刷写系统、内核、独立 `/vendor` 分区以及执行 `treblize` 重新分区存在变砖、分区损坏及数据彻底丢失风险**。刷机前请务必备份 `persist`、`efs`、`boot`、`recovery` 与个人数据。
- 必须提前**解锁 Bootloader**（会清空用户数据）。
- **验证机型范围**：仅在 **OnePlus 3（`ONEPLUS A3000`）** 上验证通过。OnePlus 3T（`msm8996pro`）或其他变体可能需要额外测试与调整。
- **无担保声明**：本项目按「原样」提供，不附带任何明示或暗示的担保，刷机后果由用户自行承担。

---

## 硬件与功能状态

| 功能 / 子系统 | 状态 | 说明 |
| :--- | :---: | :--- |
| 开机 / Phosh / 屏幕缩放持久化 | ✅ 正常 | `/etc/phosh/phoc.ini`（`scale = 2.5`）+ `op3-persist-display.service` 实现跨重启持久化 |
| Adreno 530 GPU 硬件加速 | ✅ 正常 | OpenGL ES 3.2 `V@415.0`（`/dev/kgsl-3d0`，`simple_ondemand` devfreq） |
| 触控与双击唤醒 | ✅ 正常 | `double-tap.service` + Synaptics S3320 libinput 适配 |
| USB RNDIS（`10.15.19.82`）与 SSH | ✅ 正常 | 固定 `bcdDevice=0x0223` / `bcdUSB=0x0200`（无 Windows Error 28）；默认启用 `openssh-server` |
| 系统日志（`rsyslog`） | ✅ 正常 | 默认启用 `rsyslog`（`/var/log/syslog`） |
| Wi-Fi（`wlan0`，QCA6174A） | ✅ 正常 | 配合 `wifi-fix.service` 重启自动连接 |
| 蓝牙（`hci0` / BlueBinder） | ✅ 正常 | 内核开启 `CONFIG_BT_HCIVHCI=y` + `CONFIG_BT_LE=y` + QCA6174A Rome 属性 |
| 相机（`camera.provider@2.4` / `mm-qcamera-daemon`） | ✅ 正常 | 使用预构建 Treble `/vendor` 相机 shim 与 XML 路径重定位 |
| 指纹 / Home / 电容按键 / 三段式开关 | ✅ 正常 | `fpc1020` + Home 映射为 `KEY_LEFTMETA`；`91-op3-keys.rules` 保障虚拟键盘正常弹出 |
| 音频 | ✅ 正常 | `arm_droid_card_custom.pa`（`module-droid-card rate=48000 voice_virtual_stream=true`） |
| 5 挡位电源模式（含服务器模式 GUI） | ✅ 正常 | GTK4/Libadwaita 应用（`op3-power-profile`）：`ultra-saver`、`power-saver`、`balanced`、`server`、`performance` |
| Rootfs 自动扩容（`/data` 的 90%） | ✅ 正常 | TWRP `setup.sh` 自动将 `/data/rootfs.img` 扩容至 `/data` 总容量的 **90%**（4 MiB 对齐） |
| 竖屏应用缩放（`scale-to-fit`） | ✅ 正常 | `20_op3-phosh-ui.gschema.override` 启用 `scale-to-fit=true` 适配宽屏窗口 |
| 窗口关闭按钮（`button-layout`） | ⚠️ 部分受限 | 默认配置为 `appmenu:close`，但 Phosh `docked-manager` 在手机模式启动时会覆写为 `'appmenu:'` |
| 4G LTE 数据与 SIM-PIN 检测 | ✅ 正常 | 配合 `ofono2mm` 修复（取决于 SIM 卡与运营商） |
| VoLTE 通话与无 2G/3G 地区短信 | ⚠️ 受限于基带 | OxygenOS 9.0.2 基带缺少部分运营商（如中国联通 `46001`）的活跃 VoLTE MBN |

---

## 前置步骤：开启 Treble 与 `/vendor` 分区

OnePlus 3 出厂无独立 Project Treble `/vendor` 分区。参考 [Droidian 官方 OnePlus 3 指南](https://devices.droidian.org/#/devices/oneplus3) 与 [XDA OnePlus 3/3T Treble 教程](https://forum.xda-developers.com/t/treble-unofficial-lineageos-16-0-treble-for-oneplus-3-3t.3830455)，首次刷入 Droidian 前**必须**先执行 Treblize：

1. **备份数据并解锁 Bootloader**（会清空用户数据）；如有需要可提前记录运营商 APN 设置（例如 <http://apn.how/>）。
2. **刷入支持 `/vendor` 分区的 TWRP**：
   - 从 [`Droidian-oneplus3/device-page`](https://github.com/Droidian-oneplus3/device-page/releases/tag/twrp-op3treble) 下载 [`twrp-op3treble-3.3.1-1.img`](https://github.com/Droidian-oneplus3/device-page/releases/download/twrp-op3treble/twrp-op3treble-3.3.1-1.img)。
   - 刷入并重启进入 Recovery（按住 `音量下 + 电源键`）：
     ```bash
     fastboot flash recovery twrp-op3treble-3.3.1-1.img
     ```
3. **创建 `/vendor` 分区**：
   - 在 TWRP 中进入 **Advanced → Terminal**。
   - 执行：
     ```bash
     treblize
     ```
   - 完成后重启回 TWRP，此时设备已拥有独立的 **512 MB `/vendor` 分区**（`/dev/disk/by-partlabel/vendor`）。
4. **刷入 OxygenOS 9.0.6 底包固件**：
   - 从 [`Droidian-oneplus3/device-page`（`oneplus3-firmware`）](https://github.com/Droidian-oneplus3/device-page/releases/tag/oneplus3-firmware) 下载 OnePlus 3 对应的固件包并在 TWRP 中刷入。
5. **清除分区（务必保留 `Vendor`）**：
   - 在 TWRP 中进入 **Wipe → Advanced Wipe**，勾选**除 `Vendor` 和 `USB-OTG` 外的全部选项**并滑动清除。
   - 如果 Advanced Wipe 报错，请先执行 **Wipe → Format Data**，重启回 TWRP 后再重试。

---

## 刷入 Halium 11 / Droidian API 30

从 GitHub Releases 下载以下发布产物：
- `oneplus3-halium11-boot.img`（fastboot 内核/initrd 镜像）
- `oneplus3-halium11-kernel-boot.zip`（TWRP 可刷内核包）
- `oneplus3-halium11-vendor.img` / `oneplus3-halium11-vendor.sparse.img`（基于 LineageOS 18.1 重构的 512 MB Treble `/vendor`）
- `droidian-oneplus3-api30-arm64-rootfs.zip`（已集成全部 OP3 适配的纯净 TWRP 可刷 Droidian API 30 rootfs）
- `SHA256SUMS.txt`

1. 校验哈希：
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
2. 重启至 **Bootloader**，刷入预构建的 API 30 Treble `/vendor` 镜像*（替代旧版 API 28 指南中刷入 LineageOS 16.0 Treble ROM 的步骤）*：
   ```bash
   fastboot flash vendor oneplus3-halium11-vendor.sparse.img
   ```
3. 重启至 **TWRP**，依次刷入：
   - `droidian-oneplus3-api30-arm64-rootfs.zip`（自动将 `/data/rootfs.img` 扩容至 `/data` 的 **90%**）
   - `oneplus3-halium11-kernel-boot.zip`（或使用 `fastboot flash boot oneplus3-halium11-boot.img`）
4. **重启**。首次开机在 Logo 后可能会黑屏约 30 秒，请**不要**按电源键，耐心等待 Phosh 锁屏出现。
5. 默认密码：**`1234`**；USB RNDIS SSH：`ssh droidian@10.15.19.82`。

---

## 5 挡位电源模式（`op3-power-profile`）

可在应用抽屉打开 **Power Profile**，或使用命令行切换：

```bash
op3-power-profile status
op3-power-profile set server        # 服务器模式：全频 interactive 动态调频，关闭息屏降频与服务冻结
op3-power-profile set balanced      # 均衡模式（默认）
op3-power-profile set power-saver   # 省电模式：小核 <= 1.32 GHz，大核 <= 1.71 GHz
op3-power-profile set ultra-saver   # 极致省电：小核 <= 1.19 GHz，大核 <= 1.32 GHz + 射频省电
op3-power-profile set performance   # 高性能：CPU/GPU 锁定 performance
```

---

## 仓库目录结构

- `overlay/` — Rootfs 适配文件（systemd 服务与 drop-ins、LXC 配置、`init.disabled.rc`、udev 规则、GSchema 覆写、`op3-power-profile*`、`op3-persist-display`、`op3-perf-tune.sh`、USB RNDIS/DHCP 辅助脚本）
- `patches/` — 针对 `mtp-server`（`bcdDevice=0x0223`）与 `ofono2mm`（SIM/PIN/字典遍历修复）的最小 `-p1` 补丁
- `scripts/` — `gsi-fix.sh`、`repack-bootimg.py`、`build-kernel-zip.sh`、`build-clean-rootfs.sh`
- `vendor/` — Treble `/vendor` 构建文档与 `vendor-build-prop-additions.prop`（不含闭源二进制）

---

## 许可证

多组件许可：上游 Droidian/Halium 补丁保留原始许可证（`BSD-3-Clause`、`GPL-2.0-or-later`、`GPL-3.0`/`Apache-2.0`）；全部原创 OnePlus 3 适配文件、脚本与文档采用 **MITNC-1.1（DeClaude）**，详见 [`LICENSE`](LICENSE)。
