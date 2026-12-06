# Ubuntu Touch 24.04-2.x — Xiaomi Redmi Note 8 2021 (`biloba`)

[![Latest Release](https://img.shields.io/github/v/release/joao-lisa/ubuntu-touch-device-xiaomi-biloba?label=Release&color=E95420)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Base](https://img.shields.io/badge/Ubuntu_Touch-24.04--2.x_(Noble)-orange)](https://github.com/joao-lisa/ubuntu-touch-device-xiaomi-biloba/releases/latest)
[![Halium](https://img.shields.io/badge/Halium-11.0_(Android_11)-blue)](https://halium.org)

Repositório de adaptação (device tree) e imagens pré-compiladas do **Ubuntu Touch 24.04-2.x (`noble`)** para o **Xiaomi Redmi Note 8 2021** (codename: `biloba` — MediaTek Helio G85 / MT6768).

> [!IMPORTANT]
> **Base de firmware obrigatória:** O aparelho deve estar com a ROM oficial **MIUI 12.5 (`V12.5.9.0.RCUMIXM` — Android 11)** instalada completamente antes de gravar o Ubuntu Touch, além de estar com o bootloader desbloqueado.

---

## Novidades e Correções neste Build (`24.04-2.x`)

- **Ubuntu Touch 24.04-2.2 (`noble`)**: Configurado com `systemd.unified_cgroup_hierarchy=0`, partição `system` redimensionada para `4500M` e overlay específico `24.04-2.x-overlay`.
- **Correção de Vibração (`hfd-service`)**: Regras `udev` adicionadas para `/sys/class/leds/vibrator/{activate,duration,state,brightness}` e ajuste de pulso tátil (`VibrateDurationExtraMs: 35`) em `biloba.yaml`.
- **Melhorias para Monitor Externo Sem Fio (Miracast / Aethercast)**: Propriedades `ubuntu.widi.supported=1` e `wifi.direct.interface=p2p0` ativadas, interfaces `p2p*` e `ap*` ignoradas pelo NetworkManager (`NM_UNMANAGED=1`) e serviço `systemd` configurado via wrapper em `/etc/systemd/system/aethercast.service.d/`.
- **Telefonia MediaTek (`oFono`)**: Configuração atualizada do plugin binder (`extPlugin = mtk`, `radioInterface = 1.4`) para dados móveis 4G, chamadas e SMS/MMS.
- **Compilação Rootless (`host_bin/`)**: Utilitários locais (`img2simg` via `libsparse` e `make-images-rootless.sh` com `fakeroot` + `mke2fs -d`) permitindo gerar as imagens sem depender de Docker ou `sudo mount`.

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
| **Experimental / Pendente** | Monitor Externo Sem Fio (Miracast / Aethercast — patch incluído para teste), GPS | ⚠️ |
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
