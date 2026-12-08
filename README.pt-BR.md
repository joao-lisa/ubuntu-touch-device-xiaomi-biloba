**🌐 Idioma:** [English](README.md) | **Português (Brasil)**

# Ubuntu Touch 24.04-2.x — Xiaomi Redmi Note 8 2021 (`biloba`)

[![Latest Release](https://img.shields.io/github/v/release/joao-lisa/ubuntu-touch-device-xiaomi-biloba?label=Release&color=E95420)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Base](https://img.shields.io/badge/Ubuntu_Touch-24.04--2.x_(Noble)-orange)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Halium](https://img.shields.io/badge/Halium-11.0_(Android_11)-blue)](https://halium.org)

Repositório de adaptação (device tree) e imagens pré-compiladas do **Ubuntu Touch 24.04-2.x (`noble`)** para o **Xiaomi Redmi Note 8 2021** (codename: `biloba` — MediaTek Helio G85 / MT6768).

> [!IMPORTANT]
> **Base de firmware obrigatória:** O aparelho deve estar com a ROM oficial **MIUI 12.5 (`V12.5.9.0.RCUMIXM` — Android 11)** instalada completamente antes de gravar o Ubuntu Touch, além de estar com o bootloader desbloqueado.

---

## Novidades e Correções neste Build (`24.04-2.x`)

- **Kernel `biloba-plus` (v24.04-2.2.1)**: ZRAM com LZ4/ZSTD e *writeback*, **TCP BBR como controle de congestionamento padrão**, **WireGuard** embutido, **infravermelho (IRTX/LIRC)**, NTFS (leitura/escrita) e CIFS/SMB, além de funções extras de USB gadget (ECM/NCM, HID, Mass Storage, UAC2, UVC). Detalhes e verificação em [Funcionalidades do Kernel](#funcionalidades-do-kernel-v2404-221).
- **Dinâmica da interface (`biloba.yaml`)**: recortes de *notch* configurados para painel recolhido e expandido.
- **Ubuntu Touch 24.04-2.2 (`noble`)**: Configurado com `systemd.unified_cgroup_hierarchy=0`, partição `system` redimensionada para `4500M` e overlay específico `24.04-2.x-overlay`.
- **Correção de Vibração (`hfd-service`)**: Regras `udev` adicionadas para `/sys/class/leds/vibrator/{activate,duration,state,brightness}` e ajuste de pulso tátil (`VibrateDurationExtraMs: 35`) em `biloba.yaml`.
- **Melhorias para Monitor Externo Sem Fio (Miracast / Aethercast)**: Propriedades `ubuntu.widi.supported=1` e `wifi.direct.interface=p2p0` ativadas, interfaces `p2p*` e `ap*` ignoradas pelo NetworkManager (`NM_UNMANAGED=1`) e serviço `systemd` configurado via wrapper em `/etc/systemd/system/aethercast.service.d/`.
- **Telefonia MediaTek (`oFono`)**: Configuração atualizada do plugin binder (`extPlugin = mtk`, `radioInterface = 1.4`) para dados móveis 4G, chamadas e SMS/MMS.
- **Compilação Rootless (`host_bin/`)**: Utilitários locais (`img2simg` via `libsparse` e `make-images-rootless.sh` com `fakeroot` + `mke2fs -d`) permitindo gerar as imagens sem depender de Docker ou `sudo mount`.

---

## Funcionalidades do Kernel (`v24.04-2.2.1`)

Tudo abaixo já vem ativado nas imagens desta Release — nenhum módulo extra precisa ser instalado.

### 1. ZRAM (swap comprimido na RAM)
Um dispositivo `zram0` de **2,5 GiB** é criado no boot pelo serviço `biloba-zram.service` (script `/usr/libexec/biloba-zram-setup.sh`), com algoritmo **zstd** (fallback `lz4`), `vm.swappiness=100`, `vm.page-cluster=0` e prioridade de swap `32767` (o swap em disco, se existir, só é usado depois).

`CONFIG_ZRAM=y`, `CONFIG_ZRAM_WRITEBACK=y`, `CONFIG_CRYPTO_LZ4/_LZ4HC/_ZSTD=y`.

```bash
zramctl                      # deve mostrar zram0 ~2,5G com zstd
swapon --show
systemctl status biloba-zram.service
cat /proc/sys/vm/swappiness  # 100
```

Para desativar: `sudo systemctl disable --now biloba-zram.service`.

### 2. TCP BBR + `fq` (rede mais rápida em 4G/Wi-Fi)
O BBR é o algoritmo **padrão do próprio kernel** (`CONFIG_DEFAULT_BBR=y`, `# CONFIG_DEFAULT_BIC is not set`, `CONFIG_DEFAULT_TCP_CONG="bbr"`), ou seja, vale desde o primeiro pacote enviado, mesmo antes de qualquer ajuste de usuário. O `fq` é aplicado como `qdisc` padrão no boot.

```bash
sysctl net.ipv4.tcp_congestion_control   # bbr
sysctl net.core.default_qdisc            # fq
```

### 3. WireGuard (VPN)
WireGuard está **compilado dentro do kernel** (`CONFIG_WIREGUARD=y`, fontes vendorizadas em `net/wireguard/` do [biloba-kernel](https://gitlab.com/biloba-ut/biloba-kernel)), sem necessidade de DKMS.

```bash
sudo ip link add wg0 type wireguard    # sem erro = suportado
```

Depois é só importar o arquivo `.conf` no aplicativo de VPN ou usar `wg-quick up wg0`.

### 4. Infravermelho (controle universal)
Driver MediaTek `CONFIG_MTK_IRTX_PWM_SUPPORT=y`, `CONFIG_RC_CORE=y` e `CONFIG_LIRC=y`; regra `udev` libera `/dev/irtx`, `/dev/ir-learning` e `/dev/lirc*` para o usuário `phablet`.

```bash
ls -l /dev/irtx /dev/ir-learning   # grupo phablet, modo 0666
```

O emissor fica no topo do aparelho; use um app de controle remoto que fale LIRC/IRTX para gravar e repetir códigos.

### 5. NTFS e compartilhamentos Windows (SMB/CIFS)
`CONFIG_NTFS_FS=y` com `CONFIG_NTFS_RW=y` (montagem NTFS com escrita, sem `ntfs-3g`) e `CONFIG_CIFS=y` com `CONFIG_CIFS_XATTR/POSIX` para acessar pastas compartilhadas do Windows/NAS.

```bash
sudo mount -t ntfs /dev/sdX1 /mnt/pendrive
sudo mount -t cifs //192.168.0.10/compartilhado /mnt/share -o username=user
```

### 6. USB gadget estendido (Ethernet, áudio, webcam, ISO e HID)
Funções `CONFIG_USB_CONFIGFS_{ECM,NCM,F_HID,MASS_STORAGE,F_UAC2,F_UVC}=y`, com o utilitário `biloba-usb-gadget` para transformar o celular em pendrive/CD-ROM bootável:

```bash
# Celular aparece como CD-ROM com uma ISO (ex.: instalador do Ubuntu)
sudo biloba-usb-gadget iso ~/Downloads/ubuntu-24.04.iso

# Celular aparece como pendrive com uma imagem de disco
sudo biloba-usb-gadget disk ~/Downloads/pendrive.img

# Volta ao modo USB normal (MTP/ADB)
sudo biloba-usb-gadget reset
```

---

## Download e Instalação (Flashing)

### 1. Baixar as imagens
Baixe os arquivos da [última Release publicada aqui no GitHub](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest):
- `boot.img`
- `dtbo.img`
- `system.img.zst`
- `SHA256SUMS.txt` *(opcional, para verificar a integridade)*

No terminal, na pasta onde baixou os arquivos, verifique (opcional) e extraia o `system.img`:

```bash
sha256sum -c SHA256SUMS.txt
unzstd system.img.zst
```
*(Caso não tenha o `zstd` instalado: `sudo apt install zstd` no Ubuntu/Debian).*

### 2. Gravar via Fastboot
1. Certifique-se de estar na ROM stock **MIUI 12.5 (`V12.5.9.0.RCUMIXM`)**.
2. Desligue o celular e entre no modo **Fastboot** segurando **Power + Volume Menos**, depois conecte ao PC via USB.
3. Reinicie para o modo **fastbootd** (obrigatório para gravar partições dinâmicas):
   ```bash
   fastboot reboot fastboot
   ```
   *(Aguarde aparecer a tela do `fastbootd` no aparelho).*
4. Grave as partições:
   ```bash
   fastboot flash dtbo dtbo.img
   fastboot flash boot boot.img
   fastboot flash system system.img
   ```
5. Volte ao bootloader e inicie no Recovery:
   ```bash
   fastboot reboot bootloader
   fastboot reboot recovery
   ```
6. Na tela do Recovery no celular, formate os dados (obrigatório na primeira instalação):
   - Toque em **Factory reset** -> **Format data / factory reset** -> **Format data**.
   - Volte ao menu inicial e toque em **Reboot system now**.

---

## Como Compilar do Zero

### Opção A: Direto no Host Linux (Debian/Ubuntu x86_64 — sem Docker)
```bash
# 1. Selecionar variante noble (24.04-2.x)
ln -sf deviceinfo-noble deviceinfo

# 2. Clonar ferramentas de build Halium (se ainda não existirem)
[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b main build

# 3. Compilar kernel + pacote de adaptação do device
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build.sh -b build_dir

# 4. Baixar rootfs 24.04-2.x + montar pacote OTA falso
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build/prepare-fake-ota.sh out/device_biloba_usrmerge.tar.xz ota

# 5. Gerar boot.img, dtbo.img, rootfs.img e system.img em images/
mkdir -p ota_work
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./host_bin/make-images-rootless.sh ota images ota_work
```

### Opção B: Usando o pacote pré-compilado `device_biloba_usrmerge.tar.xz` da Release (sem recompilar o kernel)
Se quiser apenas atualizar o *rootfs* do Ubuntu Touch com uma nova build diária do UBports sem recompilar o kernel:
```bash
[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b main build
mkdir -p out ota_work
wget -O out/device_biloba_usrmerge.tar.xz https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest/download/device_biloba_usrmerge.tar.xz
ln -sf deviceinfo-noble deviceinfo
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./build/prepare-fake-ota.sh out/device_biloba_usrmerge.tar.xz ota
PATH="$PWD/host_bin:/usr/sbin:/sbin:$PATH" ./host_bin/make-images-rootless.sh ota images ota_work
```

### Opção C: Via Docker
```bash
chmod +x build_auto.sh
./build_auto.sh noble
```

---

## Status do Hardware (`24.04-2.x`)

| Categoria | Funcionalidade | Status |
| :--- | :--- | :---: |
| **Tela & GPU** | Boot na interface (Lomiri), Aceleração de Hardware / Vídeo, Brilho manual e automático, Rotação, Double-tap to wake | ✅ |
| **Áudio** | Alto-falante, Fone de ouvido, Microfone, Controle de volume | ✅ |
| **Câmeras** | Foto, Vídeo, Alternar câmeras (traseira/frontal), Flash / Lanterna | ✅ |
| **Rede & Celular** | Wi-Fi, Hotspot, Bluetooth, Modo Avião, Dual SIM, Dados móveis 4G/LTE, Ligações (2G/3G), SMS, MMS | ✅ |
| **Sensores & Extras** | Leitor de Digital, LED de Notificação, Vibração (fix incluído), Cartão SD, MTP, ADB, Waydroid, Criptografia | ✅ |
| **Kernel / Extras** | ZRAM 2,5 GiB (zstd), TCP BBR + `fq`, WireGuard embutido, NTFS (leitura/escrita), CIFS/SMB, USB gadget (ISO/pendrive/HID) | ✅ |
| **Experimental / Pendente** | Monitor Externo Sem Fio (Miracast / Aethercast — patch incluído para teste), GPS, Controle remoto por infravermelho (driver e permissões incluídos; depende de app) | ⚠️ |
| **Não suportado** | Rádio FM, VoLTE (aguardando suporte IMS MediaTek upstream no UBports) | ❌ |

---

## Screenshots

<p align="center">
  <img src="screenshots/lockscreen.png" width="22%" alt="Lockscreen" />
  <img src="screenshots/app_launcher.png" width="22%" alt="App launcher" />
  <img src="screenshots/mainmenu.png" width="22%" alt="Main menu" />
  <img src="screenshots/openedappsmenu.png" width="22%" alt="Opened apps" />
</p>

## Créditos
- Port Halium 11 original (`biloba`): [Xixired / biloba-ut](https://gitlab.com/biloba-ut)
- Kernel source: [biloba-kernel (`halium-11`)](https://gitlab.com/biloba-ut/biloba-kernel)
- Sistema e Rootfs: [UBports Foundation](https://ubports.com/)
