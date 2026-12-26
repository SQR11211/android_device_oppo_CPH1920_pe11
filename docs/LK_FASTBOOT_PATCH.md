# OPPO AX5s (`CPH1920`) LK Fastboot 恢復與 dm-verity 繞過補丁技術紀錄

本文件記錄在 **OPPO AX5s (`CPH1920` / MT6765)** 上逆向原廠 `lk.bin` 並恢復被 OPPO 禁用之 **Fastboot 模式** 的完整技術分析、位址對照、位元組補丁與後續重現步驟，供未來遇到相同機型或重新刷回原廠 `lk` 時快速處理。

---

## 一、問題背景與 OPPO 禁用手法（`lk.bin` 逆向結果）

1. **Fastboot 主體程式碼完整保留在原廠 `lk.bin` 中**：
   - `fastboot_init()`（LK 映像位址 `0x2d034`）以及所有標準指令（`getvar:`、`flash:`、`erase:`、`reboot-bootloader`、`flashing unlock` 等）皆完好無損。
   - `mt_boot_init()`（`0x2bfd4`）依然會判斷 `g_boot_mode == 99 (FASTBOOT)` 並跳轉執行 `fastboot_init()`。
2. **OPPO 的禁用方式**：
   - OPPO 將 `boot_mode_select()`（`0x392c`）內所有進入 Fastboot 的判斷入口移除，僅保留 Recovery 偵測流程（PMIC RTC Recovery、`para` 分割區的 `boot-recovery`、以及開機長按音量下鍵 `mtk_detect_key(1)`）。
3. **常見僅繞過 dm-verity 的 `lk_2.bin` 之差異**：
   - 單純做過 dm-verity 繞過的 `lk_2.bin`（SHA256: `044f7a53663b8ad7d05a7cc31f8e465e44644725ceeccf9e7cdb2e522fbff0b3`）僅在檔案偏移 `0x040cd0`（LK 位址 `0x40ad0`）做了 4 bytes NOP 與分支繞過，**尚未開啟 Fastboot**。

---

## 二、補丁設計（與原廠核心 `mtk_rtc_hal_common.h` 及 LK 完全對齊）

> **位址換算說明**：MTK `lk.bin` 檔頭固定為 `0x200`（512 bytes），因此 **檔案偏移（File Offset） = LK 映像位址 + `0x200`**。

1. **保留 dm-verity 警告繞過，並複用停用區存放 Hook**：
   - 於 LK `0x40ad0`（檔案 `0x040cd0`）保留 4-byte NOP（`00 bf 00 bf`）與無條件跳轉（檔案 `0x040cdd`: `d0` → `e0`）繞過 dm-verity error 畫面。
   - 利用該段已停用的程式碼區 LK `0x40ae0..0x40b4c`（檔案 `0x040ce0..0x040d4c`，共 108 bytes）放置精簡 Thumb-2 hook。
2. **Hook `boot_mode_select()`（LK `0x3a46` / 檔案 `0x003c46`）**：
   - **保留原有 `recovery_detection()`**：確保 `boot-recovery`（`adb reboot recovery`）與開機長按「音量下」進入 Recovery 完全不受影響。
   - **恢復軟體重啟進入 Fastboot（`adb reboot bootloader` / `fastboot reboot-bootloader`）**：
     - 偵測並自動清除 PMIC `RTC_PDN1`（暫存器 `0x5b4`）**bit 13（`RTC_FAST_BOOT`）**，與核心 `rtc_mark_fast()` 及 LK `0xfa30` 寫入的位元完全對應。
     - 觸發時直接設定 `g_boot_mode = 99 (FASTBOOT)` 並立即返回（避免被插線時的 USB 關機充電流程覆蓋）。
   - **恢復硬體按鍵進入 Fastboot（開機長按「音量上 + 電源鍵」）**：
     - 讀取裝置自身的音量上鍵設定（`[cust_kpd_hw_init + 0x13c]`）並呼叫按鍵偵測；長按開機即設 `g_boot_mode = 99 (FASTBOOT)`。
3. **Hook `mt_boot_init()` 的 Fastboot 入口（LK `0x2c1d0` / 檔案 `0x02c3d0`）**：
   - 進入 Fastboot 時呼叫原生繪圖函式 `0x308a0`，在螢幕上繪製 `=> FASTBOOT mode...` 提示畫面（避免黑屏誤判當機）。

---

## 三、精確位元組補丁對照表（供重現與校驗）

### 基準映像 SHA256（5,242,880 bytes）
- **原廠 `lk.bin`**：`aca349185cb9a8594961ce5dd5e4596fa91bbf6623afa7aee88945aea0cb918f`
- **僅 dm-verity 繞過 `lk_2.bin`**：`044f7a53663b8ad7d05a7cc31f8e465e44644725ceeccf9e7cdb2e522fbff0b3`
- **完整補丁後 `lk_fastboot.bin`**：`d955a42cdc176eba084000015129ba262cb44db1338b9c6a647fb3a626350cbc`

### 檔案偏移差異（相對於原廠 `lk.bin`）

| 檔案偏移 | LK 位址 | 長度 | 原始 Bytes（hex） | 補丁後 Bytes（hex） | 說明 |
|---|---|---|---|---|---|
| `0x003c46..0x003c4a` | `0x03a46` | 4 B | `02f053ff` | `3df04bf8` | `boot_mode_select()` 導向 `0x40ae0` Hook |
| `0x02c3d0..0x02c3d4` | `0x2c1d0` | 4 B | `d3f7baff` | `14f0b6fc` | `mt_boot_init()` Fastboot 入口導向 `0x40b40` 顯示提示 |
| `0x040cd0..0x040cd4` | `0x40ad0` | 4 B | `e5f742fc` | `00bf00bf` | dm-verity 警告繞過（NOP） |
| `0x040cdd..0x040cde` | `0x40add` | 1 B | `d0` | `e0` | 條件跳轉改無條件跳轉 |
| `0x040ce0..0x040d4c` | `0x40ae0` | 108 B | 原停用區程式碼 | 見下方 Python 還原腳本 | Thumb-2 Fastboot Hook（Recovery + `RTC_PDN1` bit 13 + Vol-Up + 提示畫面） |

### 一鍵從原廠 `lk.bin` 重建 `lk_fastboot.bin` 的 Python 腳本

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

## 四、刷寫與操作備忘（下次遇到相同狀況怎麼辦）

1. **前置條件**：需先透過 `MTKClient` 解鎖 Bootloader（`seccfg` unlock）並備份原廠 `lk` / `lk2`。
2. **同時刷寫 `lk` 與 `lk2`**（避免備援槽蓋回或版本不一致）：
   - 透過 **MTKClient**（BROM 模式）：
     ```bash
     python mtk w lk,lk2 lk_fastboot.bin,lk_fastboot.bin
     ```
   - 或在已可進入的 **Fastboot** 內更新：
     ```bash
     fastboot flash lk lk_fastboot.bin
     fastboot flash lk2 lk_fastboot.bin
     ```
3. **進入各模式方式**：
   - **Fastboot 模式**：關機狀態長按 **音量上 + 電源鍵**，或執行 `adb reboot bootloader` / `fastboot reboot-bootloader`。
   - **Recovery 模式（OrangeFox）**：關機狀態長按 **音量下 + 電源鍵**，或執行 `adb reboot recovery`。
4. **已知硬體限制備忘**：
   - 本機 LK 實測 `fastboot boot <img_file>` 無效（無法單次記憶體啟動），刷入 Recovery 或 Boot 請一律使用 `fastboot flash recovery <img_file>` / `fastboot flash boot <img_file>`。
   - 若誤刷原廠完整包（OFP）導致 Fastboot 再次消失，只需用 MTKClient 檢查 `seccfg` 並重新寫入 `lk_fastboot.bin` 至 `lk` 與 `lk2` 即可恢復。
