#!/bin/bash
set -ex

if [[ $(id -u) -ne 0 ]]; then
    exec fakeroot -- "$0" "$@"
fi

HERE=$(pwd)
SRC=$(realpath "$1")
OUT=$(realpath "$2")
WORK=$(realpath "$3")

source "${HERE}/deviceinfo"

rm -rf "$WORK" "$OUT"
mkdir -p "$WORK/system" "$OUT"

install_keyring() {
    local tarball="$1"
    local tmpk="$WORK/keyring_tmp"
    rm -rf "$tmpk"
    mkdir -p "$tmpk"
    xzcat "$tarball" | tar --numeric-owner -xf - -C "$tmpk"
    local ktype
    ktype=$(grep '^    "type": ' "$tmpk/keyring.json" | cut -d: -f2 | sed -e 's/[, "]//g')
    mkdir -p "$WORK/keyrings/$ktype"
    mv "$tmpk/keyring.gpg" "$WORK/keyrings/$ktype/pubring.gpg"
    rm -rf "$tmpk"
}

if [ -e "$SRC/image-master.tar.xz" ]; then
    install_keyring "$SRC/image-master.tar.xz"
fi
if [ -e "$SRC/image-signing.tar.xz" ]; then
    install_keyring "$SRC/image-signing.tar.xz"
fi

cd "$WORK"
for pkg in rootfs.tar.xz halium_halium_arm64.tar.xz device_biloba_usrmerge.tar.xz version.tar.xz; do
    echo "Applying update: $pkg"
    rm -rf partitions
    xzcat "$SRC/$pkg" | tar --numeric-owner -xpf -
    rm -f removed

    if [ -e "system/var/lib/lxc/android/system.img" ]; then
        mv system/var/lib/lxc/android/system.img system/var/lib/lxc/android/android-rootfs.img
    fi

    if [ -d partitions ]; then
        cp -a partitions/* "$OUT/" || true
        rm -rf partitions
    fi
done

if [ -d "$WORK/keyrings" ]; then
    mkdir -p "$WORK/system/var/lib/system-image/keyrings"
fi

echo "Building ext4 rootfs.img (${deviceinfo_system_partition_size:-4500M})..."
rm -f "$OUT/rootfs.img" "$OUT/system.img"
/usr/sbin/mke2fs -t ext4 -O ^metadata_csum,^orphan_file "$OUT/rootfs.img" "${deviceinfo_system_partition_size:-4500M}" -d "$WORK/system"

echo "Converting rootfs.img to Android sparse system.img..."
"${HERE}/host_bin/img2simg" "$OUT/rootfs.img" "$OUT/system.img"

echo "Cleaning temporary unpacked rootfs..."
rm -rf "$WORK"

echo "All flashable images successfully created in $OUT!"
