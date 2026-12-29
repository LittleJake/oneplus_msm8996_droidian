# OnePlus 3 (msm8996) Droidian API 30 / Halium 11 Adaptation

**Language**: English | [简体中文](README.zh-CN.md)

> **Authorship**: The primary Droidian adaptation code, Halium LXC fixes, 5-tier Power Profile GTK4/Libadwaita app, display scale persistence daemon, rootfs automation scripts, and documentation in this repository were written by **Neon High (Gemini)** (Google Antigravity), in collaboration with repository maintainer **LittleJake** (`Jake Liu`).

Companion kernel repository: <https://github.com/LittleJake/android_kernel_oneplus_msm8996_halium_11>

---

## ⚠️ Flashing Risk & Warranty Disclaimer

- **Flashing Droidian, custom kernels, custom `/vendor` partitions, and repartitioning your device (`treblize`) can brick your device, corrupt partitions, or permanently erase your data.** Back up `persist`, `efs`, `boot`, `recovery`, and personal data before proceeding.
- **Bootloader unlocking is required** and wipes user data.
- **Tested device scope**: Verified on **OnePlus 3 (`ONEPLUS A3000`)**. OnePlus 3T (`msm8996pro`) or other variants may require additional testing or tuning.
- **NO WARRANTY**: Provided strictly "AS IS" without warranty of any kind. You assume full responsibility for any damage to your device.

---

## Hardware & Feature Status

| Feature / Subsystem | Status | Notes |
| :--- | :---: | :--- |
| Boot / Phosh / Display Scale Persistence | ✅ Working | `/etc/phosh/phoc.ini` (`scale = 2.5`) + `op3-persist-display.service` persists scale across reboots |
| Adreno 530 GPU Hardware Acceleration | ✅ Working | OpenGL ES 3.2 `V@415.0` via `/dev/kgsl-3d0`, `simple_ondemand` devfreq |
| Touch & Double-Tap to Wake | ✅ Working | `double-tap.service` + Synaptics S3320 libinput fix |
| USB RNDIS (`10.15.19.82`) & SSH | ✅ Working | Fixed `bcdDevice=0x0223` / `bcdUSB=0x0200` (no Windows Error 28); `openssh-server` enabled by default |
| System Logging (`rsyslog`) | ✅ Working | `rsyslog` enabled by default (`/var/log/syslog`) |
| Wi-Fi (`wlan0`, QCA6174A) | ✅ Working | `wifi-fix.service` ensures reliable bring-up across reboots |
| Bluetooth (`hci0` / BlueBinder) | ✅ Working | Kernel `CONFIG_BT_HCIVHCI=y` + `CONFIG_BT_LE=y` + QCA6174A Rome vendor props |
| Camera (`camera.provider@2.4` / `mm-qcamera-daemon`) | ✅ Working | Uses prebuilt Treble `/vendor` camera shims and XML path relocation |
| Fingerprint / Home / Capacitive Keys / Alert Slider | ✅ Working | `fpc1020` + Home mapped to `KEY_LEFTMETA`; `91-op3-keys.rules` preserves on-screen keyboard |
| Audio | ✅ Working | `arm_droid_card_custom.pa` (`module-droid-card rate=48000 voice_virtual_stream=true`) |
| 5-Tier Power Profile + Server Mode GUI | ✅ Working | GTK4/Libadwaita app (`op3-power-profile`): `ultra-saver`, `power-saver`, `balanced`, `server`, `performance` |
| Automatic Rootfs Expansion (90% of `/data`) | ✅ Working | TWRP `setup.sh` resizes `/data/rootfs.img` to **90%** of `/data` (4 MiB aligned) |
| Portrait UI Scaling (`scale-to-fit`) | ✅ Working | `20_op3-phosh-ui.gschema.override` enables `scale-to-fit=true` for wide apps |
| Window Close Button (`button-layout`) | ⚠️ Partial | Default set to `appmenu:close`, but Phosh `docked-manager` overrides `button-layout` to `'appmenu:'` on boot in phone mode |
| 4G LTE Data & SIM-PIN Detection | ✅ Working | Works with `ofono2mm` fixes (carrier/SIM dependent) |
| VoLTE Voice Calls & SMS (2G/3G-sunset regions) | ⚠️ Firmware Limited | OxygenOS 9.0.2 modem firmware lacks active VoLTE MBN profiles for some carriers (e.g., China Unicom `46001`) |

---

## Prerequisite: Treblize OnePlus 3 (Enable the `/vendor` Partition)

OnePlus 3 originally shipped without a separate Project Treble `/vendor` partition. Following the official [Droidian OnePlus 3 guide](https://devices.droidian.org/#/devices/oneplus3) and the [XDA OnePlus 3/3T Treble thread](https://forum.xda-developers.com/t/treble-unofficial-lineageos-16-0-treble-for-oneplus-3-3t.3830455), you **must** treblize the device once before flashing Droidian:

1. **Back up and unlock the bootloader** (wipes user data). Optionally note your carrier APN settings (e.g., from <http://apn.how/>).
2. **Flash Treble-compatible TWRP recovery**:
   - Download [`twrp-op3treble-3.3.1-1.img`](https://github.com/Droidian-oneplus3/device-page/releases/download/twrp-op3treble/twrp-op3treble-3.3.1-1.img) from [`Droidian-oneplus3/device-page`](https://github.com/Droidian-oneplus3/device-page/releases/tag/twrp-op3treble).
   - Flash and boot into recovery (`Vol-` + `Power`):
     ```bash
     fastboot flash recovery twrp-op3treble-3.3.1-1.img
     ```
3. **Create the `/vendor` partition**:
   - In TWRP, go to **Advanced → Terminal**.
   - Run:
     ```bash
     treblize
     ```
   - Reboot back into TWRP. Your device now has a dedicated **512 MB `/vendor` partition** (`/dev/disk/by-partlabel/vendor`).
4. **Flash OxygenOS 9.0.6 firmware**:
   - Download the device-specific firmware zip for OnePlus 3 from [`Droidian-oneplus3/device-page` (`oneplus3-firmware`)](https://github.com/Droidian-oneplus3/device-page/releases/tag/oneplus3-firmware) and flash it in TWRP.
5. **Wipe partitions (keep `Vendor`)**:
   - In TWRP, go to **Wipe → Advanced Wipe**, select **everything except `Vendor` and `USB-OTG`**, and swipe to wipe.
   - If Advanced Wipe reports errors, run **Wipe → Format Data** first, reboot into TWRP, and repeat Advanced Wipe.

---

## Flashing Halium 11 / Droidian API 30

Download the release deliverables from GitHub Releases:
- `oneplus3-halium11-boot.img` (fastboot kernel/initrd)
- `oneplus3-halium11-kernel-boot.zip` (TWRP flashable kernel zip)
- `oneplus3-halium11-vendor.img` / `oneplus3-halium11-vendor.sparse.img` (512 MB Treble `/vendor` reconstructed from LineageOS 18.1)
- `droidian-oneplus3-api30-arm64-rootfs.zip` (clean TWRP flashable Droidian API 30 rootfs with all OP3 adaptations)
- `SHA256SUMS.txt`

1. Verify checksums:
   ```bash
   sha256sum -c SHA256SUMS.txt
   ```
2. Reboot to **Bootloader** and flash the API 30 Treble `/vendor` image *(replaces the legacy LineageOS 16.0 Treble ROM step from older API 28 guides)*:
   ```bash
   fastboot flash vendor oneplus3-halium11-vendor.sparse.img
   ```
3. Reboot into **TWRP** and flash:
   - `droidian-oneplus3-api30-arm64-rootfs.zip` (automatically expands `/data/rootfs.img` to **90%** of `/data`)
   - `oneplus3-halium11-kernel-boot.zip` (or flash `oneplus3-halium11-boot.img` via `fastboot flash boot oneplus3-halium11-boot.img`)
4. **Reboot**. On first boot, you may see a black screen for ~30 seconds after the logo — do **not** press Power; wait for the Phosh lock screen.
5. Default password: **`1234`**. SSH over USB RNDIS: `ssh droidian@10.15.19.82`.

---

## 5-Tier Power Profile (`op3-power-profile`)

Launch **Power Profile** from the app drawer, or use the CLI:

```bash
op3-power-profile status
op3-power-profile set server        # interactive full freq, disables screen-off downclocking & sleep freeze
op3-power-profile set balanced      # default balanced interactive
op3-power-profile set power-saver   # little <= 1.32 GHz, big <= 1.71 GHz
op3-power-profile set ultra-saver   # little <= 1.19 GHz, big <= 1.32 GHz + radio saver
op3-power-profile set performance   # CPU/GPU locked to performance
```

---

## Repository Structure

- `overlay/` — Rootfs adaptation files (systemd units, drop-ins, LXC config, `init.disabled.rc`, udev rules, GSchema overrides, `op3-power-profile*`, `op3-persist-display`, `op3-perf-tune.sh`, USB RNDIS/DHCP helpers)
- `patches/` — Minimal `-p1` patches for `mtp-server` (`bcdDevice=0x0223`) and `ofono2mm` (SIM/PIN/dict-iteration fixes)
- `scripts/` — `gsi-fix.sh`, `repack-bootimg.py`, `build-kernel-zip.sh`, `build-clean-rootfs.sh`
- `vendor/` — Treble `/vendor` documentation & `vendor-build-prop-additions.prop` (no proprietary binaries)

---

## License

Multi-component license: upstream Droidian/Halium patches keep their original licenses (`BSD-3-Clause`, `GPL-2.0-or-later`, `GPL-3.0`/`Apache-2.0`); all original OnePlus 3 adaptation files, scripts, and documentation are licensed under **MITNC-1.1 (DeClaude)**. See [`LICENSE`](LICENSE).
