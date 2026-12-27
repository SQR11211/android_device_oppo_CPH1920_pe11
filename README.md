# PixelExperience Plus 11 Device Tree for OPPO AX5s (CPH1920)

Device tree for **OPPO AX5s (`CPH1920`, MediaTek MT6765 / Helio P35)** running **PixelExperience Plus 11 (Android 11 / SDK 30)** on top of stock Android 8.1 (VNDK 27) vendor.

## Device Specifications
- **SoC**: MediaTek MT6765 (Helio P35, ARM64)
- **GPU**: PowerVR Rogue GE8320 (GLES 3.2)
- **Display**: 6.2" 720x1520 IPS LCD (waterdrop notch)
- **Kernel**: Linux 4.9.77+ ([android_kernel_oppo_mt6765](https://github.com/SQR11211/android_kernel_oppo_mt6765), branch `eleven`)
- **Vendor Blobs**: [android_vendor_oppo_CPH1920_pe11](https://github.com/SQR11211/android_vendor_oppo_CPH1920_pe11), branch `eleven`
- **Recovery (OrangeFox R12.0)**: [android_device_OPPO_CPH1920](https://github.com/SQR11211/android_device_OPPO_CPH1920), branch `main`

## Bootloader & Fastboot Restoration (`lk.bin` Patch)
OPPO disables Fastboot entry points inside stock `lk.bin`'s `boot_mode_select()` while leaving `fastboot_init()` (`0x2d034`) and `mt_boot_init()` (`g_boot_mode == 99`) intact.

See **[docs/LK_FASTBOOT_PATCH.md](docs/LK_FASTBOOT_PATCH.md)** for the full reverse-engineering breakdown, exact Thumb-2 hook offsets (`0x3a46`, `0x2c1d0`, `0x40ad0..0x40b4c`), reproducible Python patch script (restoring Vol-Up + Power, `adb reboot bootloader` via PMIC `RTC_PDN1` `0x5b4` bit 13, dm-verity bypass, and `=> FASTBOOT mode...` banner), SHA256 checksums, and flashing notes.

## Verified Working Features (SELinux Enforcing + FDE)
- **Security**: SELinux `Enforcing`, `ro.adb.secure=1`, stock FDE encryption (`forceencrypt=/dev/block/platform/bootdevice/by-name/metadata`, `/dev/block/dm-0`, Trustonic Keymaster 3.0 + Gatekeeper 1.0 + ARM64 CE AES, Flattened APEX)
- **RIL / Telephony**: 4G LTE-A (CA), IMS / VoLTE (`MtkDynamicImsService`, Voice/UT/SMS)
- **Camera & Media**: Rear/front photo capture & 30fps video recording, hardware video decode/encode (`OMX.MTK.VIDEO.*` AVC, HEVC, MPEG4, VP8/VP9, H263, MPEG2) via kernel MDP `ioctl_ex` port
- **Connectivity & Audio**: Wi-Fi (direct NVRAM load, no `Err=0x01`), Bluetooth, FM Radio (built-in `FMRadio` with 10 kHz MTK JNI fix), audio playback/recording
- **Sensors & Power**: All 11 hardware sensors, legacy battery mV & temperature reporting, multitouch (10 slots), USB Host / ADB

## Required Source Patches (`patches/`)
Apply the patches in `patches/` to the corresponding PixelExperience 11 repositories before building `aosp_CPH1920-userdebug`:
1. `0001-frameworks_opt_telephony-sync-all-apns-for-mtk-volte.patch` — Sync all APNs on Radio HAL 1.0–1.3 for MTK VoLTE/IMS
2. `0002-frameworks_av-cameraservice-guard-hidl-dead-object.patch` — Guard HIDL `DEAD_OBJECT` in `CameraHardwareInterface::stopPreview`
3. `0003-system_core-healthd-legacy-battery-mv-and-temp.patch` — Support `ro.cph1920.legacy_battery=true` mV/temp units
4. `0004-packages_apps_FMRadio-fix-mtk-10khz-freq-and-drop-libmedia.patch` — Fix MTK 10 kHz frequency scale and drop unused `libmedia` dependency
5. `0005-vendor_aosp-taiwan-apns-for-lte-and-volte.patch` — Add/fix Taiwan carrier LTE & IMS APNs

## CPH1920 performance setup

- Apply patch 0003 to a clean PE11 system/core checkout. It now also ignores the legacy charge_counter node that returns a rounded percentage instead of microamp-hours. Keep ro.cph1920.legacy_battery=true.
- Keep TARGET_USES_HWC2 enabled. PE11 frameworks/native already initializes mDebugDisableHWC to false. Revert any local override forcing client composition before rebuilding SurfaceFlinger.
- Use the companion vendor tree for 768 MiB RAM-only swap, top-app idle CPU preference and the MTK shared-buffer polling fix. The recovery fstab stays unchanged.
- Check the generated kernel config with `sh scripts/check-cph1920-perf.sh out/.config` from the companion kernel checkout.

### Optional on-device ART compilation

Run from this repository on a POSIX host with a single authorized USB device. The first command only reports current compilation modes. Run the second while charging, cool, idle and screen off. Package updates and Android background compilation may change these modes. Full compilation uses additional storage. No app data is cleared and running processes are left alone.

```sh
adb -d shell sh -s < tools/cph1920-art.sh
adb -d shell sh -s -- --apply < tools/cph1920-art.sh
```

After boot, check /proc/swaps for zram0, /proc/sys/vm/page-cluster for 0 and /dev/stune/top-app/schedtune.prefer_idle for 1. Check SurfaceFlinger with `adb -d shell dumpsys SurfaceFlinger | grep "h/w composer enabled"`.
