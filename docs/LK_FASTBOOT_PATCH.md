# OPPO AX5s (`CPH1920`) LK Fastboot Restoration & dm-verity Bypass Patch Guide

This document records the reverse-engineering findings, memory/file offset map, exact binary patch, and reproduction steps used to restore the OPPO-disabled **Fastboot mode** on stock `lk.bin` for **OPPO AX5s (`CPH1920` / MT6765)**, serving as a reference if the device is ever flashed back to stock LK or if the same platform is encountered again.

---

## 1. Background & How OPPO Disabled Fastboot (`lk.bin` Analysis)

1. **The Fastboot stack is completely intact inside stock `lk.bin`**:
   - `fastboot_init()` (LK image offset `0x2d034`) and all standard commands (`getvar:`, `flash:`, `erase:`, `reboot-bootloader`, `flashing unlock`, etc.) are preserved.
   - `mt_boot_init()` (`0x2bfd4`) still checks `g_boot_mode == 99 (FASTBOOT)` and jumps into `fastboot_init()`.
2. **How OPPO disabled it**:
   - OPPO removed all Fastboot entry checks from `boot_mode_select()` (`0x392c`), leaving only Recovery triggers (PMIC RTC Recovery, `boot-recovery` in the `para` partition, and Volume Down key detection `mtk_detect_key(1)`).
3. **Difference from dm-verity-only patched `lk_2.bin`**:
   - The commonly circulated dm-verity-bypassed `lk_2.bin` (SHA256: `044f7a53663b8ad7d05a7cc31f8e465e44644725ceeccf9e7cdb2e522fbff0b3`) only applies a 4-byte NOP and branch bypass at file offset `0x040cd0` (LK offset `0x40ad0`) to skip the dm-verity error screen; it does **not** re-enable Fastboot.

---

## 2. Patch Design (Aligned with Stock Kernel `mtk_rtc_hal_common.h` & LK)

> **Offset conversion**: MediaTek `lk.bin` has a fixed `0x200` (512-byte) partition header, so **File Offset = LK Image Offset + `0x200`**.

1. **Preserve the dm-verity warning bypass and reuse its dead code region for hooks**:
   - Keep the 4-byte NOP (`00 bf 00 bf`) at LK `0x40ad0` (file `0x040cd0`) and unconditional branch (`d0` → `e0` at file `0x040cdd`) to bypass the dm-verity warning screen.
   - Place compact Thumb-2 hooks in the now-unused code region at LK `0x40ae0..0x40b4c` (file `0x040ce0..0x040d4c`, 108 bytes).
2. **Hook `boot_mode_select()` (LK `0x3a46` / file `0x003c46`)**:
   - **Preserve `recovery_detection()`**: `boot-recovery` (`adb reboot recovery`) and holding **Volume Down** on boot continue to enter Recovery normally.
   - **Restore software reboot to Fastboot (`adb reboot bootloader` / `fastboot reboot-bootloader`)**:
     - Detect and automatically clear PMIC `RTC_PDN1` (register `0x5b4`) **bit 13 (`RTC_FAST_BOOT`)**, matching both kernel `rtc_mark_fast()` and LK `0xfa30`.
     - When set, immediately assign `g_boot_mode = 99 (FASTBOOT)` and return so the USB off-mode charging path cannot override it.
   - **Restore hardware key entry (hold Volume Up + Power on boot)**:
     - Read the device's own Volume Up key mapping (`[cust_kpd_hw_init + 0x13c]`) and check key press state; holding it on boot sets `g_boot_mode = 99 (FASTBOOT)`.
3. **Hook the Fastboot entry in `mt_boot_init()` (LK `0x2c1d0` / file `0x02c3d0`)**:
   - Invoke the stock screen-drawing routine `0x308a0` to render the `=> FASTBOOT mode...` banner when entering Fastboot (preventing a blank black screen).

---

## 3. Exact Binary Patch Table & Verification

### Reference Image SHA256 Checksums (5,242,880 bytes)
- **Stock `lk.bin`**: `aca349185cb9a8594961ce5dd5e4596fa91bbf6623afa7aee88945aea0cb918f`
- **dm-verity-only `lk_2.bin`**: `044f7a53663b8ad7d05a7cc31f8e465e44644725ceeccf9e7cdb2e522fbff0b3`
- **Patched `lk_fastboot.bin`**: `d955a42cdc176eba084000015129ba262cb44db1338b9c6a647fb3a626350cbc`

### File Offset Diffs (Relative to Stock `lk.bin`)

| File Offset | LK Offset | Size | Original Bytes (hex) | Patched Bytes (hex) | Description |
|---|---|---|---|---|---|
| `0x003c46..0x003c4a` | `0x03a46` | 4 B | `02f053ff` | `3df04bf8` | Redirect `boot_mode_select()` call to `0x40ae0` hook |
| `0x02c3d0..0x02c3d4` | `0x2c1d0` | 4 B | `d3f7baff` | `14f0b6fc` | Redirect `mt_boot_init()` Fastboot entry to `0x40b40` banner hook |
| `0x040cd0..0x040cd4` | `0x40ad0` | 4 B | `e5f742fc` | `00bf00bf` | dm-verity warning bypass (NOP) |
| `0x040cdd..0x040cde` | `0x40add` | 1 B | `d0` | `e0` | Change conditional branch to unconditional branch |
| `0x040ce0..0x040d4c` | `0x40ae0` | 108 B | Unused code region | See Python script below | Thumb-2 Fastboot hook (Recovery + `RTC_PDN1` bit 13 + Vol-Up + banner) |

### Reproducible Python Script to Rebuild `lk_fastboot.bin` from Stock `lk.bin`

```python
import hashlib, pathlib

src = pathlib.Path("lk.bin").read_bytes()
assert hashlib.sha256(src).hexdigest() == "aca349185cb9a8594961ce5dd5e4596fa91bbf6623afa7aee88945aea0cb918f", "Unexpected stock lk.bin!"

buf = bytearray(src)
patches = [
    (0x003c46, bytes.fromhex("3df04bf8")),
    (0x02c3d0, bytes.fromhex("14f0b6fc")),
    (0x040cd0, bytes.fromhex("00bf00bf")),
    (0x040cdd, bytes.fromhex("e0")),
    (0x040ce0, bytes.fromhex(
        "10b582b0c5f704ff00281fd10023019301a940f2b450c7f7b5f8bdf804008004"
        "03d50020cef794ff0ae0c4f7c5ff084b7b441b68b3f83c01c5f79cf8002805d0"
        "044b7b441b6863221a60012002b010bdb8f9200092fa200000bf00bf00bf00bf"
        "08b5eff7adfebff7fffa08bd"
    )),
]
for off, data in patches:
    buf[off:off + len(data)] = data

out = bytes(buf)
assert hashlib.sha256(out).hexdigest() == "d955a42cdc176eba084000015129ba262cb44db1338b9c6a647fb3a626350cbc"
pathlib.Path("lk_fastboot.bin").write_bytes(out)
print("Patched lk_fastboot.bin OK")
```

---

## 4. Flashing & Usage Notes

1. **Prerequisites**: Unlock the bootloader (`seccfg` unlock) via `MTKClient` first, and keep a backup of stock `lk` and `lk2`.
2. **Flash both `lk` and `lk2` together** (prevents fallback slot mismatch):
   - Via **MTKClient** (BROM mode):
     ```bash
     python mtk w lk,lk2 lk_fastboot.bin,lk_fastboot.bin
     ```
   - Or from an already working **Fastboot** session:
     ```bash
     fastboot flash lk lk_fastboot.bin
     fastboot flash lk2 lk_fastboot.bin
     ```
3. **Entering Boot Modes**:
   - **Fastboot mode**: Power off and hold **Volume Up + Power**, or run `adb reboot bootloader` / `fastboot reboot-bootloader`.
   - **Recovery mode (OrangeFox)**: Power off and hold **Volume Down + Power**, or run `adb reboot recovery`.
4. **Known Hardware Quirks & Recovery**:
   - `fastboot boot <image>` does **not** work on this device's LK; always flash images directly (`fastboot flash recovery <image>` / `fastboot flash boot <image>`).
   - If flashing a full stock OFP package removes Fastboot again, verify `seccfg` unlock status in `MTKClient` and re-write `lk_fastboot.bin` to both `lk` and `lk2`.
