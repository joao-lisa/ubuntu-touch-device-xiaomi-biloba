#!/bin/sh
set -e

if [ ! -b /dev/zram0 ]; then
    modprobe zram 2>/dev/null || true
fi

if [ ! -b /dev/zram0 ]; then
    exit 0
fi

# Only configure if zram0 is not already active in /proc/swaps
if ! grep -q "/dev/zram0" /proc/swaps; then
    cur_size=$(cat /sys/block/zram0/disksize 2>/dev/null || echo 0)
    # Target 2.5 GiB (2684354560 bytes) for 4GB RAM biloba
    target_size=2684354560
    if [ "$cur_size" -lt "$target_size" ]; then
        echo 1 > /sys/block/zram0/reset 2>/dev/null || true
        if grep -q "zstd" /sys/block/zram0/comp_algorithm 2>/dev/null; then
            echo zstd > /sys/block/zram0/comp_algorithm 2>/dev/null || true
        elif grep -q "lz4" /sys/block/zram0/comp_algorithm 2>/dev/null; then
            echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null || true
        fi
        echo "$target_size" > /sys/block/zram0/disksize
    fi
    /usr/sbin/mkswap /dev/zram0
    /usr/sbin/swapon -p 32767 /dev/zram0
fi

# Tune VM parameters for compressed RAM swap and BBR networking
sysctl -w vm.swappiness=100 >/dev/null 2>&1 || true
sysctl -w vm.page-cluster=0 >/dev/null 2>&1 || true
sysctl -w net.core.default_qdisc=fq >/dev/null 2>&1 || true
sysctl -w net.ipv4.tcp_congestion_control=bbr >/dev/null 2>&1 || true
