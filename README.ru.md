# Дерево для ubuntu touch ТОЛЬКО ДЛЯ MIUI 12 (Xioami redmi note 8 2021)

![Картинка с девайсом](https://gitlab.com/biloba-ut/ut-hw-models/-/raw/biloba_changes/Phones/Xiaomi%20Redmi%20Note%208%20(2021)/Xiaomi%20Redmi%20Note%208%20(2021).png?ref_type=heads)

[Страница о девайсе](https://devices.ubuntu-touch.io/device/biloba/)

## Инструкция по сборке

Для сборки требуется только docker

```bash
chmod +x build_auto.sh
./build_auto.sh <focal или noble>
```

Результат сохраняется в директорию images.

### Сборка образов из пребилдов адаптаций (без компиляции ядра)

```bash
[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b main build # Клонирует репозиторий с сборочными скриптами если те не склонированы
GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 https://codeberg.org/Biloba-UT/prebuilds.git # Клонирует репозиторий с пребилдами без образов для прошивки
mv prebuilds/device_adaptations out
rm -rdf prebuilds
source build_functions.sh
choice_deviceinfo <focal или noble>
build_ota_package ota
build_flashable_images ota images # Конвертирует ota пакет в образы для прошивки
```

### Результат сборки

boot.img — linux + halium initrd

rootfs.img — сырой root файловой системы в формате ext4

system.img — rootfs.img преобразован в формат android sparse format

dtbo.img - dtbo из miui

## Назначение сборочных скриптов

build_auto.sh - собирает адаптации, ota и образы для варианта из первого аргумента.

build_ci.sh - собирает адаптации, ota и образы для всех возможных вариантов.

## Функции ядра (`v24.04-2.2.1`)

Всё перечисленное уже включено в образы этого релиза — ничего дополнительно устанавливать не нужно.

### 1. ZRAM (сжатый своп в оперативной памяти)
При загрузке сервис `biloba-zram.service` (скрипт `/usr/libexec/biloba-zram-setup.sh`) создаёт устройство `zram0` объёмом **2,5 ГиБ** с алгоритмом **zstd** (запасной вариант — `lz4`), `vm.swappiness=100`, `vm.page-cluster=0` и приоритетом свопа `32767` (своп на диске, если он есть, используется только после него).

`CONFIG_ZRAM=y`, `CONFIG_ZRAM_WRITEBACK=y`, `CONFIG_CRYPTO_LZ4/_LZ4HC/_ZSTD=y`.

```bash
zramctl                      # должен показать zram0 ~2,5G с zstd
swapon --show
systemctl status biloba-zram.service
cat /proc/sys/vm/swappiness  # 100
```

Отключить: `sudo systemctl disable --now biloba-zram.service`.

### 2. TCP BBR + `fq` (быстрее сеть в 4G/Wi-Fi)
BBR — это **алгоритм по умолчанию в самом ядре** (`CONFIG_DEFAULT_BBR=y`, `# CONFIG_DEFAULT_BIC is not set`, `CONFIG_DEFAULT_TCP_CONG="bbr"`), то есть он работает с первого же отправленного пакета, ещё до каких-либо пользовательских настроек. `fq` назначается как `qdisc` по умолчанию при загрузке.

```bash
sysctl net.ipv4.tcp_congestion_control   # bbr
sysctl net.core.default_qdisc            # fq
```

### 3. WireGuard (VPN)
WireGuard **вкомпилирован в ядро** (`CONFIG_WIREGUARD=y`, исходники лежат в `net/wireguard/` репозитория [biloba-kernel](https://gitlab.com/biloba-ut/biloba-kernel)), DKMS не нужен.

```bash
sudo ip link add wg0 type wireguard    # без ошибки = поддерживается
```

Дальше достаточно импортировать файл `.conf` в приложении для VPN или выполнить `wg-quick up wg0`.

### 4. Инфракрасный порт (универсальный пульт)
Драйвер MediaTek `CONFIG_MTK_IRTX_PWM_SUPPORT=y`, `CONFIG_RC_CORE=y` и `CONFIG_LIRC=y`; правило `udev` открывает `/dev/irtx`, `/dev/ir-learning` и `/dev/lirc*` для пользователя `phablet`.

```bash
ls -l /dev/irtx /dev/ir-learning   # группа phablet, режим 0666
```

Излучатель находится в верхней части аппарата; используйте приложение-пульт, работающее через LIRC/IRTX, чтобы записывать и повторять коды.

### 5. NTFS и общие папки Windows (SMB/CIFS)
`CONFIG_NTFS_FS=y` вместе с `CONFIG_NTFS_RW=y` (монтирование NTFS с записью, без `ntfs-3g`) и `CONFIG_CIFS=y` с `CONFIG_CIFS_XATTR/POSIX` для доступа к общим папкам Windows/NAS.

```bash
sudo mount -t ntfs /dev/sdX1 /mnt/pendrive
sudo mount -t cifs //192.168.0.10/share /mnt/share -o username=user
```

### 6. Расширенный USB gadget (Ethernet, звук, веб-камера, ISO и HID)
Функции `CONFIG_USB_CONFIGFS_{ECM,NCM,F_HID,MASS_STORAGE,F_UAC2,F_UVC}=y` и утилита `biloba-usb-gadget`, превращающая телефон в загрузочную флешку/CD-ROM:

```bash
# Телефон определяется как CD-ROM с ISO (например, установщик Ubuntu)
sudo biloba-usb-gadget iso ~/Downloads/ubuntu-24.04.iso

# Телефон определяется как флешка с образом диска
sudo biloba-usb-gadget disk ~/Downloads/pendrive.img

# Вернуть обычный режим USB (MTP/ADB)
sudo biloba-usb-gadget reset
```

---

## Прошивка

Для начала нужно скачать [пребилды](https://codeberg.org/Biloba-UT/prebuilds): images-0 это 20.04, images_noble это 24.04(тестовый нестабильный плохой другие синонимы сюда). или [собрать прошивку самому](#Инструкция-по-сборке)

После этого нужно прошить стоковую версию V12.5.9.0.RCUMIXM начисто (flash_all).

Затем необходимо перезагрузиться в загрузчик (отключите телефон и зажмите кнопку громкости вниз и кнопку питания, пока не появится надпись fastboot). После этого отпустите кнопки, и запустите комманду fastboot reboot fastboot

Потом запустите эти комманды в терминале (в той директории куда вы скачивали пребилды):

```bash
fastboot flash dtbo dtbo.img
fastboot flash boot boot.img
fastboot flash system system.img
fastboot reboot bootloader
```

Подождите пока не появиться надпись fastboot и запустите комманду fastboot reboot recovery

Когда телефон загрузится в recovery, нужно протапать 'Factory reset' -> 'Format data/factory reset' -> 'Format data'. После этого просто перезагрузите телефон.

## Скриншоты

![Локскрин](screenshots/lockscreen.png) ![Меню запуска приложений](screenshots/app_launcher.png) ![Главное меню](screenshots/mainmenu.png) ![Меню запущеных приложений](screenshots/openedappsmenu.png)
