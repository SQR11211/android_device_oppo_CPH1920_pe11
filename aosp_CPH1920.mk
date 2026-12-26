# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit Pixel Experience Plus 11 common phone config
$(call inherit-product, vendor/aosp/config/common_full_phone.mk)

# Inherit CPH1920 device config
$(call inherit-product, device/oppo/CPH1920/device.mk)

PRODUCT_DEVICE := CPH1920
PRODUCT_NAME := aosp_CPH1920
PRODUCT_BRAND := OPPO
PRODUCT_MODEL := OPPO AX5s
PRODUCT_MANUFACTURER := OPPO

PRODUCT_GMS_CLIENTID_BASE := android-oppo

TARGET_BOOT_ANIMATION_RES := 720
TARGET_GAPPS_ARCH := arm64
TARGET_INCLUDE_LIVE_WALLPAPERS := false
TARGET_INCLUDE_STOCK_ARCORE := false

# Keep stock CPH1920 fingerprint for vendor & Play Integrity compatibility
BUILD_FINGERPRINT := OPPO/CPH1920/CPH1920:8.1.0/O11019/1626863192:user/release-keys
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="full_oppo6765_18510-user 8.1.0 O11019 1626863192 release-keys"
