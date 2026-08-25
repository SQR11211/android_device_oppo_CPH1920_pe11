# LineageOS 17.1 device tree — OPPO CPH1920 (AX5s)

MT6765 (Helio P35), non-Treble, ported from stock Android 8.1 (O11019) to LineageOS 17.1.
Paired kernel: https://github.com/SQR11211/android_kernel_oppo_mt6765 (same branch name `lineage-17.1`).

> **Note:** This entire port — the blob extraction, every fix described below, all build
> debugging, and this README — was done by [Claude](https://claude.ai) (Anthropic's AI model),
> operating autonomously through Claude Code under the repo owner's direction. No human wrote
> or debugged this device tree by hand. Treat claims here as a diligent AI's findings, not a
> human kernel engineer's — verify anything safety-critical yourself.

## Current status (2026-08-25)

**Build succeeds. On-device boot fails — hangs at the OPPO logo, never reaches the boot animation.**

`mka bacon` produces a fully signed OTA zip (~892MB) and all three images (boot/system/vendor)
fit comfortably within partition size limits. But after flashing, the device hangs at the logo:
no adb, no boot animation, and no kernel panic in the LK bootloader log (expdb partition).
**This is unresolved.** Whoever picks this up should start at "Next steps" below and avoid
re-investigating the dead ends listed further down.

## Device-specific constraints

- **No dtbo partition on this device.** Don't chase `BOARD_KERNEL_SEPARATED_DTBO` or go hunting
  for `.dtbo` files — this device uses MTK's own `odmdtbo` mechanism, which is unrelated to AOSP's
  dtbo path. See the comments around lines 78-104 in `BoardConfig.mk`.
- **VNDK uses `PRODUCT_EXTRA_VNDK_VERSIONS := 27`** (in device.mk), NOT `BOARD_VNDK_VERSION`.
  The latter only accepts `"current"` in this build system; setting it to 27 fails the build outright.
- **`BOARD_AVB_ENABLE := false`, testkey-signed, verity off.** The bootloader must be unlocked
  or this build will not boot at all — that's a separate failure mode from the logo hang.
- **`BUILD_FINGERPRINT` in `lineage_CPH1920.mk` is deliberately pinned to the stock 8.1 string**
  (`OPPO/CPH1920/CPH1920:8.1.0/O11019/...`), so the 8.1 vendor blobs pass their own fingerprint
  checks. Do not "correct" this to a Lineage fingerprint string.

## Two boot-blocking bugs found and fixed (cmdline + rc import path)

Both of these were required together — fixing only one left the symptom completely unchanged:

1. **`ro.hardware` was `"unknown"`.** `BOARD_KERNEL_CMDLINE` in `BoardConfig.mk` (line ~44) was
   missing `androidboot.hardware=mt6765`. Without it, `system/core/init/init.cpp` derives
   `ro.hardware=unknown`, so `init.rc`'s `import /vendor/etc/init/hw/init.${ro.hardware}.rc`
   expands to a nonexistent `init.unknown.rc`. None of MTK's 17 vendor rc files load —
   including the one that does `mount_all /vendor/etc/fstab.mt6765`. No `on fs`, no `on boot`,
   surfaceflinger/bootanimation never start. Fixed by appending
   `androidboot.hardware=mt6765` to `BOARD_KERNEL_CMDLINE`.
   Do NOT copy this from a `.dts` source file's bootargs and assume it's live — verify against
   the actual `Image.gz-dtb` tail or a built `boot.img`, since the appended dtb (`mt6765.dtb`)
   and the dts you'd naturally go read (`oppo6765_18511.dtb`) are two different files, and only
   one of them is what's actually concatenated onto the kernel.

2. **`ro.mtkrc.path` was undefined.** MTK's `init.mt6765.rc` builds 5 import paths from this
   property (connectivity, volte, mal, sensor_1_0, modem rc files). Stock sets it via
   `/vendor/default.prop`; AOSP's default property list does not. A missing import just logs
   an INFO line and continues — no crash, no visible symptom beyond those specific rc files
   never being parsed. Fixed in `device.mk` via `PRODUCT_DEFAULT_PROPERTY_OVERRIDES`.

Even with both fixes applied and confirmed present in the flashed `boot.img`/`vendor` image,
**the device still hangs at the logo.** The root cause of the remaining hang has not been found.

## Dead ends already ruled out — don't re-investigate these

With on-device evidence (see "Diagnostics" below), the following were checked and are NOT
the cause of the remaining hang:

- **FDE / encryption.** `/data` is a clean, unencrypted ext4 (only `lost+found` and `media`
  exist) — not an encryption/decryption problem.
- **dm-verity.** `CONFIG_MTK_DM_VERITY_OFF=y` in the kernel config, and the DT fstab gives
  `/system` `fsmgr_flags="wait"` (no verity check requested).
- **Kernel panic.** The `expdb` partition (`mmcblk0p7`, LK bootloader log with AEE exception
  records) shows zero panic records after a failed boot — the kernel is not crashing.
- **Incomplete/corrupt flash.** Mounting `system`/`vendor` directly in TWRP confirms the correct
  build is actually on the partitions, with a normal system-as-root layout.
- **Missing service binaries in vendor rc files** (~23 dangling `service` execs across MTK's rc
  files where the binary was never extracted). `Service::Start` just disables the service and
  returns before forking — this cannot hang boot, only disable individual features.
- **dtbo path** — see "Device-specific constraints" above; there is no dtbo on this device, so
  this can't be a dtbo build/flash issue.

## Diagnostics — what works and what doesn't on this hardware

- adb is only reachable in TWRP (`product:omni_CPH1920`, device shows as `recovery`), not in a
  hung normal boot.
- `expdb` (`mmcblk0p7`, 20MB) holds the LK bootloader's own log, not Android's. First 10MB is
  zero-padded; real data starts at the 10MB offset. This is the only panic evidence source that
  currently works.
- **ramoops/pstore does NOT work for this.** TWRP boots its own kernel (4.9.77+, built separately
  from ours), and its pstore reserved-memory address doesn't match our kernel's
  `CONFIG_PSTORE_MEM_ADDR=0x54410000`, so a failed normal boot's ramoops buffer is unreachable
  from TWRP. `/dev/mem` also doesn't exist in the TWRP kernel (`CONFIG_DEVMEM` not built), so
  there's no way to manually read MTK's ram_console either.
- A TWRP recovery image was rebuilt with our own kernel (script: `rpk1.sh` in the build host,
  not committed here) specifically to align the pstore address for ramoops capture. This was
  built but **not yet confirmed to actually capture a hang's ramoops** — that's the next
  concrete diagnostic step (see below).

## Next steps for whoever picks this up

1. **Flash the pstore-aligned recovery, then capture ramoops from an actual hang.** Boot
   normally, let it sit at the logo for ~2 minutes, then do a **warm reboot only** (long-press
   power — do NOT pull the battery or fully power off, since ramoops lives in DRAM and a cold
   boot will likely reset/relocate that region). Immediately re-enter recovery and read
   `/sys/fs/pstore/console-ramoops`. If this is empty even with matching addresses, the kernel
   is dying before pstore's panic handler ever runs, which points to something in very early
   platform init (clock/PMIC/DDR training) rather than in the Android userspace boot sequence.
2. **If ramoops still comes up empty, get a UART log.** This device has no working `/dev/mem`
   or accessible early-console path from software; a hardware UART tap on the debug pins is the
   only way to see output before ramoops would even be initialized.
3. Consider whether the boot hang is actually pre-kernel (LK/bootloader stage) rather than
   Android — the "no AEE exception" evidence rules out a kernel *panic*, but doesn't rule out
   the kernel or LK hanging without panicking.

## Build instructions

```
source build/envsetup.sh   # do NOT pipe this — piping puts lunch/mka in a subshell
lunch omni_CPH1920-userdebug
mka bacon
```
Output: `out/target/product/CPH1920/lineage-17.1-*-UNOFFICIAL-CPH1920.zip`

Before flashing anything, back up the `boot` and `vendor` partitions.

