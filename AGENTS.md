# AGENTS.md — AI Agent Maintenance Guide for OnePlus 3 Droidian Adaptation

> **Authorship**: Primarily authored by **Neon High (Gemini)** (Google Antigravity) with **LittleJake** (`Jake Liu`).

---

## 1. Architecture & Repositories

- **Kernel repo**: `https://github.com/LittleJake/android_kernel_oneplus_msm8996_halium_11` (branch `halium-11.0-port`)
- **Droidian adaptation repo**: `https://github.com/LittleJake/oneplus_msm8996_droidian` (branch `main`)
- **Target**: OnePlus 3 (`ONEPLUS A3000`, `15801`, `hw_version=16`), Generic Droidian API 30 (Halium 11), Phosh
- **Vendor**: Scheme A independent 512 MB ext4 `/vendor` (`/dev/disk/by-partlabel/vendor`)

---

## 2. Key Design Decisions & Traps

1. **Never put proprietary vendor blobs or personal data in git or clean rootfs zips.**
   - Keep `vendor/` text-only (`README.md`, `vendor-build-prop-additions.prop`).
   - Exclude `boot-diag*`, `live-diag*`, `*.orig`, `*.bak`, SSH host keys, and NetworkManager Wi-Fi profiles from clean rootfs images.
2. **USB RNDIS**:
   - Windows requires stable `bcdDevice=0x0223` and `bcdUSB=0x0200` in `/usr/sbin/mtp-configfs` (see `patches/mtp-server/mtp-configfs-bcddevice.patch`) and `/usr/lib/droidian/device/mtp-configfs.conf`.
3. **Display Scale Persistence**:
   - Phosh's `ApplyMonitorsConfig` is in-memory only under `phoc`. `/usr/local/bin/op3-persist-display` watches `org.gnome.Mutter.DisplayConfig` `MonitorsChanged` and atomically writes `/etc/phosh/phoc.ini`.
   - `/etc/phosh/phoc.ini` MUST be owned by `droidian:droidian`.
4. **Phosh `button-layout` Quirk**:
   - `20_op3-phosh-ui.gschema.override` sets `scale-to-fit=true` (persists cleanly) and `button-layout='appmenu:close'`.
   - However, Phosh's `docked-manager` actively writes `'appmenu:'` on boot in phone mode. Do not falsely claim `button-layout` persists unconditionally without verifying on a live cold boot.
5. **Android LXC Silencing**:
   - `/var/lib/lxc/android/config` bind-mounts `/etc/lxc-android-op3/init.disabled.rc` read-only and mounts a 4 MB `tmpfs` at `/acct`.
   - Keep `healthd` and `health-hal-2-1` disabled; Droidian's native `upowerd` reads `/sys/class/power_supply/battery` directly.
6. **5-Tier Power Profile**:
   - `server` tier uses full-range `interactive` (NOT locked `performance` clock) and disables screen-off downclocking/freeze & radio power saving, syncing UPower to `balanced`.
   - Always validate `/etc/sudoers.d/op3-power-profile` with `visudo -cf` (`0440 root:root`).
7. **Storage Resize**:
   - Always compute `90%` of `/data` total size aligned down to 4 MiB blocks, and never shrink below the extracted image size.
8. **License Hygiene**:
   - Preserve upstream licenses for patched files (`ofono2mm` BSD-3-Clause, `mtp-server` GPL-3.0/Apache-2.0, `lxc-android` GPL-2.0-or-later). Keep original adaptation code/docs under **MITNC-1.1 (DeClaude)**.

---

## 3. Verification Checklist Before Publishing Releases

- `sha256sum -c SHA256SUMS.txt` passes.
- `e2fsck -fn` on `vendor.img` exits 0; `simg2img` round-trip matches raw `vendor.img` byte-for-byte.
- `e2fsck -fy` on modified `rootfs.img` exits 0; `unzip -t` passes on both `.zip` files.
- Live phone regression checks: `systemctl --failed` is 0; `usb0`, `wlan0`, `hci0` UP; `upower` reports live battery; `rsyslog` writes `/var/log/syslog`; `op3-power-profile status` works.

---

# AGENTS.md 中文速览

> 本适配仓库与 AI 维护手册主要由 **Neon High (Gemini)**（Google Antigravity）编写，维护者为 **LittleJake**。

- **仓库边界**：严禁向 Git 或干净 rootfs 镜像提交闭源 vendor 二进制、个人 Wi-Fi 配置、SSH 主机私钥、调试脚本（`boot-diag*`）或 `.orig`/`.bak` 备份。
- **关键坑点**：`phoc.ini` 属主必须为 `droidian:droidian`；Phosh `docked-manager` 会在手机模式启动时覆写 `button-layout`；`sudoers` 必须 `0440 root:root` 并过 `visudo -cf`；`vendor.sparse.img` 修改 `vendor.img` 后必须重新 `img2simg` 并回环校验；`server` 电源挡位使用全频 `interactive` 而非锁定最大频率。
- **发布校验**：`SHA256SUMS.txt`、`e2fsck`、`simg2img` 回环、`unzip -t` 全部通过后方可发布。
