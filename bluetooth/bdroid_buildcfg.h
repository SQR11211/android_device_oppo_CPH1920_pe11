/*
 * Copyright (C) 2012 The Android Open Source Project
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#ifndef _BDROID_BUILDCFG_H
#define _BDROID_BUILDCFG_H

/*
 * Fluoride build-time configuration for CPH1920.
 *
 * BoardConfig.mk sets BOARD_BLUETOOTH_BDROID_BUILDCFG_INCLUDE_DIR to this
 * directory. build/make/core/soong_config.mk:107 turns that into Soong's
 * BtConfigIncludeDir, and system/bt/internal_include/bt_target.h:33 includes
 * this file unconditionally -- so the directory has to exist even when there is
 * nothing to override. Without it every Fluoride module fails as
 * "missing dependencies: device/oppo/CPH1920/bluetooth", which is how
 * audio.a2dp.default failed the first systemimage build.
 *
 * Everything here overrides an #ifndef default in bt_target.h. Keep this file
 * minimal: the MTK stack is driven by the vendor blobs
 * (libbluetooth_mtk.so, libbt-vendor.so, bluetooth@1.0-impl-mediatek.so),
 * not by compile-time Fluoride tuning.
 */

/* Vendor-specific HCI command support. The MediaTek vendor library implements
 * the LE vendor capabilities VSC, and the BLE feature set the stack advertises
 * is gated on this. */
#define BLE_VND_INCLUDED TRUE

/* BTM_DEF_LOCAL_NAME is deliberately NOT set here. On Android 10 the adapter
 * name comes from PRODUCT_MODEL ("OPPO AX5s") at runtime, so hardcoding a
 * build-time name only risks disagreeing with it. */

#endif /* _BDROID_BUILDCFG_H */
