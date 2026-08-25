#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base_telephony.mk)

# Inherit from CPH1920 device
$(call inherit-product, device/oppo/CPH1920/device.mk)

# Inherit some common LineageOS stuff
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_CPH1920
PRODUCT_DEVICE := CPH1920
PRODUCT_MANUFACTURER := OPPO
PRODUCT_BRAND := OPPO
PRODUCT_MODEL := OPPO AX5s

PRODUCT_GMS_CLIENTID_BASE := android-oppo

# Fingerprint of the stock ROM this device tree was built against.
# Keeps stock vendor blobs happy and lets SafetyNet basic attest work.
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRODUCT_NAME=CPH1920 \
    PRIVATE_BUILD_DESC="full_oppo6765_18511-user 8.1.0 O11019 1616154336 release-keys"

BUILD_FINGERPRINT := OPPO/CPH1920/CPH1920:8.1.0/O11019/1616154336:user/release-keys
