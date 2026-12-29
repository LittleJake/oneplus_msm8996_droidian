# Changelog

> Primary authorship of all OnePlus 3 Droidian adaptation work and documentation: **Neon High (Gemini)** (Google Antigravity), maintained by **LittleJake** (`Jake Liu`).

---

## Release 1.0 (2026-12-29) — Clean OnePlus 3 Droidian API 30 / Halium 11 Adaptation

### Added
- **Initial services**: Enabled `openssh-server` (`ssh.service`) and `rsyslog` (`rsyslog.service`, persistent `/var/log/syslog`) by default.
- **Storage auto-resize**: Updated `setup.sh` and `gsi-fix.sh` to dynamically expand `/data/rootfs.img` to **90% of `/data` total size** (4 MiB aligned).
- **Display scale persistence**: Added `/etc/phosh/phoc.ini` (`droidian:droidian`, `scale = 2.5`), `/usr/local/bin/op3-persist-display`, and `/etc/systemd/user/op3-persist-display.service` watching `org.gnome.Mutter.DisplayConfig` `MonitorsChanged`.
- **5-tier Power Profile system + GTK4/Libadwaita GUI**:
  - `ultra-saver`, `power-saver`, `balanced`, `server` (full dynamic `interactive` scaling without locking max clock; disables screen-off downclocking/freeze & radio power saving), `performance`.
  - Files: `/usr/local/sbin/op3-power-profile-apply`, `/etc/sudoers.d/op3-power-profile`, `/etc/op3-power-profile.conf`, `op3-power-profile.service`, `op3-power-profile-sync.service`, `/usr/local/bin/op3-power-profile`, `op3-power-profile.desktop`.
- **Phosh / GTK UI overrides**: Added `20_op3-phosh-ui.gschema.override` (`scale-to-fit=true`, `button-layout='appmenu:close'`) and `/etc/skel/.config/gtk-{3.0,4.0}/settings.ini` (`gtk-decoration-layout=appmenu:close`).
- **Performance tuning**: `op3-perf-tune.service` + `op3-perf-tune.sh` (switches Adreno 530 GPU from `msm-adreno-tz` to `simple_ondemand`, tunes `interactive` & `cpu_boost`).
- **LXC `/acct` tmpfs**: Added `lxc.mount.entry = tmpfs acct tmpfs mode=0755,nosuid,nodev,noexec,size=4M 0 0` in `/var/lib/lxc/android/config` (eliminates ~96 `EROFS` errors).
- **Hardware & HAL services**: `wifi-fix.service`, `double-tap.service`, `90-backlight.rules`, `91-op3-keys.rules`, `arm_droid_card_custom.pa`, `ofono/binder.conf`, systemd drop-ins (`ModemManager`, `ofono`, `phosh`, `mtp-configfs@`, `99-kernel44-compat.conf`), `droid-get-bt-address.sh`, `move-home`, `dhcpd`.
- **Scheme A `/vendor` documentation**: Added `vendor/README.md` and `vendor/vendor-build-prop-additions.prop` documenting all 42 added properties, 124 migrated libs, 30 firmwares, 4 fingerprint libs, 4 camera shims, 7 camera XMLs, and 3 ELF binary patches.

### Disabled / Masked
- **Android LXC (`init.disabled.rc`)**: Disabled legacy Halium defaults (`lmkd`, `vendor.imsdatadaemon`, `vendor.ims_rtp_daemon`, `vendor.audio-hal-2-0`, `vendor.audio-hal`, `vendor.usb-hal-1-1`, `console`) plus 7 OnePlus 3 additions (`keystore`, `statsd`, `loc_launcher`, `vendor.dataqti`, `healthd`, `health-hal-2-1`, and `storaged` — eliminating ~20/min battery log spam and 1/s `IHealth/default` `ctl.interface_start` spam while native `upowerd` reads `/sys/class/power_supply/battery`).
- **systemd masks**: Masked `fstrim.service`, `fstrim.timer`, and `lxc-net.service`.

### Fixed
- **`mtp-server` (`patches/mtp-server/mtp-configfs-bcddevice.patch`)**: Writes `bcdDevice` (`0x0223`) and `bcdUSB` (`0x0200`) in RNDIS configfs gadget setup, eliminating Windows Error 28.
- **`ofono2mm` (`patches/ofono2mm/ofono2mm-op3-fixes.patch`)**: Fixed `mm_modem_intefaces` typo, `props` -> `mprops`, missing `self.set_props()`, `PrimarySimSlot` handling, dict-mutation-during-iteration crash, `old_props.copy()`, and `Present.value` Variant truthiness check.
- **Clean rootfs packaging**: Removed all personal Wi-Fi configs, SSH host keys, `boot-diag.service`, `/var/log/live-diag*`, and `.orig`/`.bak` files from the clean release zip.
- **VoLTE experiment cleanly rolled back**: Confirmed OxygenOS 9.0.2 modem firmware lacks China Unicom `46001` active VoLTE MBN (`IImsRadio@1.0` returns `GENERIC_FAILURE`).

---

# 更新日志（中文摘要）

> 全部 Droidian 适配改动与文档主要由 **Neon High (Gemini)**（Google Antigravity）编写，维护者为 **LittleJake**。

- **新增**：默认启用 `openssh-server` 与 `rsyslog`；安装时自动扩容 rootfs 至 `/data` 的 **90%**；`op3-persist-display` 跨重启持久化屏幕缩放；5 挡位「电源模式」系统与 GTK4/Libadwaita 应用（含 `server` 服务器模式）；`scale-to-fit=true` 竖屏缩放与关闭按钮默认项；LXC `/acct` 4 MB tmpfs 挂载；`op3-perf-tune`（GPU `simple_ondemand`）。
- **禁用**：Android LXC 新增禁用 `keystore`、`statsd`、`loc_launcher`、`vendor.dataqti`、`healthd`、`health-hal-2-1` 与 `storaged`（消除每 6 秒电池日志与每秒一次 `IHealth/default` `ctl.interface_start` 刷屏，原生 `upowerd` 正常读取电量）；mask `fstrim.{service,timer}` 与 `lxc-net.service`。
- **修复**：`mtp-configfs` 固定 `bcdDevice=0x0223` / `bcdUSB=0x0200`；`ofono2mm` 3 处上游 bug 修复；干净打包排除调试脚本与个人数据；VoLTE 实验补丁已干净回滚。
