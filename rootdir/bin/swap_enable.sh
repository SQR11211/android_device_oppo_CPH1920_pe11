#!/system/bin/sh
#
# zram sizing, invoked by the swap_enable_init service that MediaTek's
# init.mt6765.rc:123 defines and starts unconditionally from its `on fs` block
# (init.mt6765.rc:141-142, after mount_all).
#
# This is a rewrite of stock's /system/etc/swap_enable.sh rather than a copy.
# Stock's version is a straight-line if/elif chain that also pokes two OPPO
# private sysfs nodes:
#     /proc/sys/vm/direct_swappiness
#     /sys/module/lowmemorykiller/parameters/almk_swap_ratio1
# Neither exists in this kernel build -- direct_swappiness is an OPPO vm patch
# and lowmemorykiller was replaced by the userspace lmkd on Android 10 -- so
# those writes are dropped here. Everything a write targets below is checked for
# existence first, because a failed redirect in a `oneshot` service just leaves
# zram unconfigured and swapon then fails silently.
#
# Sizing follows stock's own table for this SoC family: <=2GB RAM -> 1.5GB zram,
# <=3GB -> 1.6GB, <=4GB -> 2GB, above that 1GB. The CPH1920 ships in 2GB/3GB/4GB
# variants so all three of the low branches are reachable on real hardware.
#
# comp_algorithm is lz4, matching stock. init.mt6765.rc:137 tries to write zstd
# to the same node just before starting this service, but CONFIG_CRYPTO_ZSTD is
# not set in this kernel (KERNEL_OBJ/.config:4475), so that write fails and the
# node keeps its default; setting lz4 explicitly here is what actually takes
# effect. CONFIG_ZRAM=y (:1160) and CONFIG_SWAP=y (:52) are both present.

MemTotal=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
[ -z "$MemTotal" ] && exit 0

if [ "$MemTotal" -le 2097152 ]; then
    disksize=1610612736
    swappiness=180
elif [ "$MemTotal" -le 3145728 ]; then
    disksize=1717986918
    swappiness=160
elif [ "$MemTotal" -le 4194304 ]; then
    disksize=2147483648
    swappiness=160
else
    disksize=1073741824
    swappiness=160
fi

[ -w /sys/block/zram0/comp_algorithm ] && echo lz4 > /sys/block/zram0/comp_algorithm
[ -w /sys/block/zram0/disksize ] || exit 0
echo "$disksize" > /sys/block/zram0/disksize || exit 0
[ -w /proc/sys/vm/swappiness ] && echo "$swappiness" > /proc/sys/vm/swappiness

mkswap /dev/block/zram0 || exit 0
swapon /dev/block/zram0
