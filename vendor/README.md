# Scheme A Treble `/vendor` Partition Reconstruction Guide (OnePlus 3)

No proprietary Qualcomm or OnePlus binary blobs are committed to this repository.
This directory documents how the independent **512 MB ext4 `/vendor` partition** (`oneplus3-halium11-vendor.img`) is reconstructed from official `lineage-18.1-20240305-nightly-oneplus3-signed.zip` (which originally uses a non-Treble `/system/vendor` layout).

## Partition Layout
- Partition: `/dev/disk/by-partlabel/vendor` (e.g. `/dev/sdf5`)
- Filesystem: ext4, **536,870,912 bytes** (512 MB), ~314 MB used / 70%
- Sparse format for fastboot: `img2simg oneplus3-halium11-vendor.img oneplus3-halium11-vendor.sparse.img`

## Required Migrations & Additions from LOS 18.1
1. **124 migrated shared libraries** (`LOS /system/lib*` -> `/vendor/lib*`):
   - `android.hardware.{camera,radio,wifi,nfc,bluetooth,health,soundtrigger,usb,power,cas,secure_element,tetheroffload}*`
   - `vendor.display.config@1.0~1.9`, `vendor.nxp.*`, `vendor.qti.*`, `vendor.lineage.{livedisplay,touch,trust,power}*`
   - Camera, TEE, DRM, and support libs (`libcameraservice.so`, `libmm-qcamera.so`, `lib_oneplus_md.so`, `libFNVfbEngineHAL.so`, `libkeymaster3device.so`, `libsoftkeymasterdevice.so`, `libdrm.so`, `libminijail.so`, `libyuv.so`, etc.)
2. **30 migrated firmware files** (`LOS /system/etc/firmware` -> `/vendor/firmware/`):
   - `tfa98xx.cnt` (amplifier calibration)
   - `cpp_firmware_v1_10_0.fw` (camera CPP)
   - `tp/{fw_synaptics_15801.img, fw_synaptics_15801b.img, fw_synaptics_15811.img, fw_synaptics_touchkey.img}`
   - `mbn_ota/mcfg_sw/*` & `mbn_ota/mcfg_sw_NoCDMA/*`
3. **4 fingerprint HAL / TEE libs** (`/vendor/lib64/`):
   - `hw/fingerprint.msm8996.so`, `lib_fpc_tac_shared.so`, `vendor.oneplus.fingerprint.extension@1.0.so`, `vendor.oneplus.hardware.ifaa@2.0.so`
4. **4 camera compatibility shims** (32-bit & 64-bit, `/vendor/lib/` and `/vendor/lib64/`):
   - `libui_shim.so` (exports `_ZN7android13GraphicBuffer4lockEjPPv`)
   - `libcutils_shim.so` (exports legacy `strcpy8to16`, `strcpylen8to16`, `strdup8to16`, `strlen8to16`, `strncpy16to8`, `strndup16to8`, `strnlen16to8`)
5. **7 camera XML configs** (`/vendor/etc/camera/`):
   - `camera_config.xml`, `csidtg_camera.xml`, `csidtg_chromatix.xml`, `imx179_chromatix.xml`, `imx298_chromatix.xml`, `s5k3p8_chromatix.xml`, `s5k3p8sp_chromatix.xml`
6. **3 ELF binary patches**:
   - `/vendor/lib/libmmcamera2_sensor_modules.so`: replace hardcoded `/system/etc/camera/` with `/vendor/etc/camera/`
   - `/vendor/lib/libmms_hal_vstab.so`: add `DT_NEEDED: libui_shim.so`
   - `/vendor/lib/libmms_warper_vstab.so`: add `DT_NEEDED: libui_shim.so`
7. **`/vendor/build.prop` additions (`0600 root:root`)**:
   - Append the properties listed in [`vendor-build-prop-additions.prop`](vendor-build-prop-additions.prop) (RIL, QCA6174A Rome Bluetooth, NFC, Fluence audio, sensors, video, radio extras).
   - Deliberately **exclude** display/gralloc overrides and forced `dsds` dual-SIM props.

---

# 方案 A 独立 Treble `/vendor` 构建说明（中文摘要）

本仓库不包含任何高通/一加闭源二进制固件。`oneplus3-halium11-vendor.img`（512 MB ext4）由官方 `lineage-18.1-20240305-nightly-oneplus3-signed.zip` 重构而成：迁入 124 个依赖库、30 份固件、4 个指纹库、4 个相机 Shim、7 份相机 XML，对 `libmmcamera2_sensor_modules.so` 与 `libmms_{hal,warper}_vstab.so` 打二进制补丁，并将 [`vendor-build-prop-additions.prop`](vendor-build-prop-additions.prop) 合入 `/vendor/build.prop`（权限 `0600 root:root`）。
