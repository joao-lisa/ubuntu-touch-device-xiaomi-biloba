**🌐 Language:** **English** | [Português (Brasil)](README.pt-BR.md)

# Ubuntu Touch 24.04-2.x — Xiaomi Redmi Note 8 2021 (`biloba`)

[![Latest Release](https://img.shields.io/github/v/release/joao-lisa/ubuntu-touch-device-xiaomi-biloba?label=Release&color=E95420)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Base](https://img.shields.io/badge/Ubuntu_Touch-24.04--2.x_(Noble)-orange)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Halium](https://img.shields.io/badge/Halium-11.0_(Android_11)-blue)](https://halium.org)

Device tree (adaptation) repository and prebuilt images of **Ubuntu Touch 24.04-2.x (`noble`)** for the **Xiaomi Redmi Note 8 2021** (codename: `biloba` — MediaTek Helio G85 / MT6768).

> [!IMPORTANT]
> **Required firmware base:** The device must have the official **MIUI 12.5 (`V12.5.9.0.RCUMIXM` — Android 11)** ROM fully installed before flashing Ubuntu Touch, and the bootloader must be unlocked.

---

## What's New and Fixed in This Build (`24.04-2.x`)

- **`biloba-plus` kernel (v24.04-2.2.1)**: ZRAM with LZ4/ZSTD and *writeback*, **TCP BBR as the default congestion control**, built-in **WireGuard**, **infrared (IRTX/LIRC)**, NTFS (read/write) and CIFS/SMB, plus extra USB gadget functions (ECM/NCM, HID, Mass Storage, UAC2, UVC). Details and verification in [Kernel Features](#kernel-features-v2404-221).
- **UI tuning (`biloba.yaml`)**: notch cutouts configured for collapsed and expanded panels.
- **Ubuntu Touch 24.04-2.2 (`noble`)**: Configured with `systemd.unified_cgroup_hierarchy=0`, `system` partition resized to `4500M`, and the dedicated `24.04-2.x-overlay` overlay.
- **Vibration fix (`hfd-service`)**: `udev` rules added for `/sys/class/leds/vibrator/{activate,duration,state,brightness}` and haptic pulse tuning (`VibrateDurationExtraMs: 35`) in `biloba.yaml`.
- **Wireless external display improvements (Miracast / Aethercast)**: `ubuntu.widi.supported=1` and `wifi.direct.interface=p2p0` properties enabled, `p2p*` and `ap*` interfaces ignored by NetworkManager (`NM_UNMANAGED=1`), and the `systemd` service configured through a wrapper in `/etc/systemd/system/aethercast.service.d/`.
- **MediaTek telephony (`oFono`)**: Updated binder plugin configuration (`extPlugin = mtk`, `radioInterface = 1.4`) for 4G mobile data, calls and SMS/MMS.
- **Rootless build (`host_bin/`)**: Local utilities (`img2simg` via `libsparse` and `make-images-rootless.sh` using `fakeroot` + `mke2fs -d`) to build the images without Docker or `sudo mount`.

---

## Kernel Features (`v24.04-2.2.1`)

Everything below is already enabled in this Release's images — no extra modules need to be installed.

### 1. ZRAM (compressed swap in RAM)
A **2.5 GiB** `zram0` device is created at boot by `biloba-zram.service` (script `/usr/libexec/biloba-zram-setup.sh`), using **zstd** (fallback `lz4`), `vm.swappiness=100`, `vm.page-cluster=0` and swap priority `32767` (disk swap, if any, is only used afterwards).

`CONFIG_ZRAM=y`, `CONFIG_ZRAM_WRITEBACK=y`, `CONFIG_CRYPTO_LZ4/_LZ4HC/_ZSTD=y`.

```bash
zramctl                      # should show zram0 ~2.5G with zstd
swapon --show
systemctl status biloba-zram.service
cat /proc/sys/vm/swappiness  # 100
```

To disable: `sudo systemctl disable --now biloba-zram.service`.

### 2. TCP BBR + `fq` (faster networking on 4G/Wi-Fi)
BBR is the kernel's **built-in default** (`CONFIG_DEFAULT_BBR=y`, `# CONFIG_DEFAULT_BIC is not set`, `CONFIG_DEFAULT_TCP_CONG="bbr"`), so it applies from the very first packet, before any user tuning. `fq` is applied as the default `qdisc` at boot.

```bash
sysctl net.ipv4.tcp_congestion_control   # bbr
sysctl net.core.default_qdisc            # fq
```

### 3. WireGuard (VPN)
WireGuard is **built into the kernel** (`CONFIG_WIREGUARD=y`, sources vendored in `net/wireguard/` of [biloba-kernel](https://gitlab.com/biloba-ut/biloba-kernel)), no DKMS required.

```bash
sudo ip link add wg0 type wireguard    # no error = supported
```

Then just import the `.conf` file in the VPN app or use `wg-quick up wg0`.

### 4. Infrared (universal remote)
MediaTek driver `CONFIG_MTK_IRTX_PWM_SUPPORT=y`, `CONFIG_RC_CORE=y` and `CONFIG_LIRC=y`; a `udev` rule grants the `phablet` user access to `/dev/irtx`, `/dev/ir-learning` and `/dev/lirc*`.

```bash
ls -l /dev/irtx /dev/ir-learning   # group phablet, mode 0666
```

The emitter is at the top of the device; use a remote-control app that speaks LIRC/IRTX to record and replay codes.

### 5. NTFS and Windows shares (SMB/CIFS)
`CONFIG_NTFS_FS=y` with `CONFIG_NTFS_RW=y` (NTFS mounting with write support, no `ntfs-3g`) and `CONFIG_CIFS=y` with `CONFIG_CIFS_XATTR/POSIX` to access Windows/NAS shared folders.

```bash
sudo mount -t ntfs /dev/sdX1 /mnt/pendrive
sudo mount -t cifs //192.168.0.10/shared /mnt/share -o username=user
```

### 6. Extended USB gadget (Ethernet, audio, webcam, ISO and HID)
Functions `CONFIG_USB_CONFIGFS_{ECM,NCM,F_HID,MASS_STORAGE,F_UAC2,F_UVC}=y`, with the `biloba-usb-gadget` utility to turn the phone into a bootable flash drive/CD-ROM:

```bash
# Phone appears as a CD-ROM with an ISO (e.g. Ubuntu installer)
sudo biloba-usb-gadget iso ~/Downloads/ubuntu-24.04.iso

# Phone appears as a flash drive with a disk image
sudo biloba-usb-gadget disk ~/Downloads/pendrive.img

# Back to normal USB mode (MTP/ADB)
sudo biloba-usb-gadget reset
```

---

## Download and Installation (Flashing)

### 1. Download the images
Download the files from the [latest Release published here on GitHub](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest):
- `boot.img`
- `dtbo.img`
- `system.img.zst`
- `SHA256SUMS.txt` *(optional, to verify integrity)*

In a terminal, in the folder where you downloaded the files, verify (optional) and extract `system.img`:

```bash
sha256sum -c SHA256SUMS.txt
unzstd system.img.zst
```
*(If `zstd` is not installed: `sudo apt install zstd` on Ubuntu/Debian).*

### 2. Flash via Fastboot
1. Make sure you are on the stock **MIUI 12.5 (`V12.5.9.0.RCUMIXM`)** ROM.
2. Power off the phone and enter **Fastboot** mode by holding **Power + Volume Down**, then connect it to the PC via USB.
3. Reboot into **fastbootd** (required to flash dynamic partitions):
   ```bash
   fastboot reboot fastboot
   ```
   *(Wait for the `fastbootd` screen to appear on the device).*
4. Flash the partitions:
   ```bash
   fastboot flash dtbo dtbo.img
   fastboot flash boot boot.img
   fastboot flash system system.img
   ```
5. Return to the bootloader and boot into Recovery:
   ```bash
   fastboot reboot bootloader
   fastboot reboot recovery
   ```
6. On the phone's Recovery screen, format the data (mandatory on first install):
   - Tap **Factory reset** -> **Format data / factory reset** -> **Format data**.
   - Go back to the main menu and tap **Reboot system now**.

---

## Building from Scratch

### Option A: Directly on a Linux host (Debian/Ubuntu x86_64 — no Docker)
```bash
# 1. Select the noble variant (24.04-2.x)
ln -sf deviceinfo-noble deviceinfo

# 2. Clone the Halium build tools (if not already present)
[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b main build

# 3. Build kernel + device adaptation package
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build.sh -b build_dir

# 4. Download the 24.04-2.x rootfs + assemble the fake OTA package
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build/prepare-fake-ota.sh out/device_biloba_usrmerge.tar.xz ota

# 5. Generate boot.img, dtbo.img, rootfs.img and system.img in images/
mkdir -p ota_work
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./host_bin/make-images-rootless.sh ota images ota_work
```

### Option B: Using the prebuilt `device_biloba_usrmerge.tar.xz` from the Release (no kernel rebuild)
If you only want to update the Ubuntu Touch *rootfs* with a new UBports daily build without rebuilding the kernel:
```bash
[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b main build
mkdir -p out ota_work
wget -O out/device_biloba_usrmerge.tar.xz https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest/download/device_biloba_usrmerge.tar.xz
ln -sf deviceinfo-noble deviceinfo
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build/prepare-fake-ota.sh out/device_biloba_usrmerge.tar.xz ota
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./host_bin/make-images-rootless.sh ota images ota_work
```

### Option C: Using Docker
```bash
chmod +x build_auto.sh
./build_auto.sh noble
```

---

## Hardware Status (`24.04-2.x`)

| Category | Feature | Status |
| :--- | :--- | :---: |
| **Display & GPU** | UI boot (Lomiri), hardware/video acceleration, manual and automatic brightness, rotation, double-tap to wake | ✅ |
| **Audio** | Loudspeaker, headphones, microphone, volume control | ✅ |
| **Cameras** | Photo, video, camera switching (rear/front), flash / torch | ✅ |
| **Network & Cellular** | Wi-Fi, hotspot, Bluetooth, airplane mode, dual SIM, 4G/LTE mobile data, calls (2G/3G), SMS, MMS | ✅ |
| **Sensors & Extras** | Fingerprint reader, notification LED, vibration (fix included), SD card, MTP, ADB, Waydroid, encryption | ✅ |
| **Kernel / Extras** | 2.5 GiB ZRAM (zstd), TCP BBR + `fq`, built-in WireGuard, NTFS (read/write), CIFS/SMB, USB gadget (ISO/flash drive/HID) | ✅ |
| **Experimental / Pending** | Wireless external display (Miracast / Aethercast — patch included for testing), GPS, infrared remote control (driver and permissions included; requires an app) | ⚠️ |
| **Not supported** | FM radio, VoLTE (awaiting upstream MediaTek IMS support in UBports) | ❌ |

---

## Screenshots

<p align="center">
  <img src="screenshots/lockscreen.png" width="22%" alt="Lockscreen" />
  <img src="screenshots/app_launcher.png" width="22%" alt="App launcher" />
  <img src="screenshots/mainmenu.png" width="22%" alt="Main menu" />
  <img src="screenshots/openedappsmenu.png" width="22%" alt="Opened apps" />
</p>

## Credits
- Original Halium 11 port (`biloba`): [Xixired / biloba-ut](https://gitlab.com/biloba-ut)
- Kernel source: [biloba-kernel (`halium-11`)](https://gitlab.com/biloba-ut/biloba-kernel)
- System and Rootfs: [UBports Foundation](https://ubports.com/)
