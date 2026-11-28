# NixOS Configuration

Configuración modular para tres hosts: **PC** (Ryzen + RTX 4070), **Laptop** (i7-8750H + RTX 2060 + Intel UHD 630) y **Ally** (ASUS ROG Ally X RC72LA - Ryzen Z1 Extreme + RDNA 3).

## Estructura

```
├── flake.nix                 # Entrada principal
├── hosts/
│   ├── pc/                   # Configuración PC
│   │   ├── configuration.nix
│   │   ├── hardware-configuration.nix
│   │   ├── lisandro.nix
│   │   └── theme.nix
│   ├── laptop/               # Configuración Laptop
│   │   ├── configuration.nix
│   │   ├── hardware-configuration.nix
│   │   ├── lisandro.nix
│   │   └── theme.nix
│   └── ally/                 # Configuración ASUS ROG Ally X
│       ├── configuration.nix
│       ├── hardware-configuration.nix
│       ├── lisandro.nix
│       ├── theme.nix
│       ├── ally-hardware.nix    # Hardware específico (audio, BT, touchscreen, etc.)
│       ├── ally-gaming.nix      # Gaming stack (Gamescope, Steam, GameMode, MangoHud)
│       ├── ally-power.nix       # Gestión energía (HHD: TDP, fan, RGB, power button)
│       └── ally-session.nix     # Session switching (SDDM, Plasma, Gamescope, Maliit)
├── system/                   # Módulos de sistema
│   ├── core/
│   ├── desktop/
│   ├── greeter/
│   ├── hardware/
│   └── services/
├── home/                     # Módulos de usuario
│   ├── niri/
│   ├── pkgconf/
│   └── secrets/
└── wallpapers/
```

## Instalación rápida

```bash
# 1. Clonar
git clone https://github.com/xDarkHeroHDYTz/nixos-conf ~/.nixos-conf
cd ~/.nixos-conf

# 2. Hardware configuration (solo primera vez)
# PC:
sudo cp /etc/nixos/hardware-configuration.nix hosts/pc/
# Laptop:
sudo cp /etc/nixos/hardware-configuration.nix hosts/laptop/
# Ally:
sudo cp /etc/nixos/hardware-configuration.nix hosts/ally/

# 3. Secrets (sops/age)
# Generar clave age si no existe:
# age-keygen -o ~/.config/sops/age/keys.txt
# Editar .sops.yaml con tu clave pública
# nix-shell -p sops age
# sops home/secrets/secrets.yaml

# 4. Rebuild
# PC:
sudo nixos-rebuild switch --flake .#pc
# Laptop:
sudo nixos-rebuild switch --flake .#laptop
# Ally:
sudo nixos-rebuild switch --flake .#ally
```

## Secure Boot + TPM2 (LUKS)

```bash
# 1. Keys
nix-shell -p sbctl
sudo sbctl create-keys
sudo sbctl enroll-keys --microsoft

# 2. TPM2 enrollment (desbloqueo automático)
# Requiere kernel con CONFIG_TPM2=y y systemd-cryptenroll
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-uuid/<UUID_ROOT>
# Repetir para swap si se desea

# 3. Verificar
sbctl verify
```

## Comandos útiles

```bash
# Actualizar flake
nfu         # nix flake update --flake ~/.nixos-conf

# Rebuild
nrt         # nixos-rebuild test --flake ~/.nixos-conf#$HOST
nrs         # nixos-rebuild switch --flake ~/.nixos-conf#$HOST

# Limpieza
ncg         # nix-collect-garbage -d
nso         # nix-store --optimise -vv

# Con nh (recomendado): muestra diff, limpia generaciones viejas
nh os switch
```

## Hosts

| Host | CPU | GPU | Desktop |
|------|-----|-----|---------|
| pc | Ryzen | RTX 4070 (dedicada) | Niri + Noctalia |
| laptop | i7-8750H | RTX 2060 + Intel UHD 630 (Prime) | Niri + Noctalia |
| ally | AMD Ryzen Z1 Extreme (8C/16T) | AMD Radeon RDNA 3 (12 CU) | Plasma 6 (Desktop) + Gamescope (Gaming) |

## Características principales

- **WM**: Niri (scrollable-tiling) con Noctalia (launcher/paneles)
- **Estilo**: Stylix (Gruvbox-warm en PC, Nord en Laptop)
- **Seguridad**: sops/age para secrets, firewall nftables (zona drop), DNS-over-TLS, LibreWolf hardened
- **Gaming**: Steam + WIVRN + gamemode + mangohud + Proton (NVAPI, NTSync)
- **Creatividad**: Artcraft suite (Photo/Film/CAD/Vector) vía MCP en OpenCode
- **IA local**: Ollama (CUDA) en 127.0.0.1:11434
- **Virtualización**: KVM/QEMU + VirGL + passthrough NVIDIA
- **Autoupgrade**: Diario 05:00 (solo con AC), desde este repo

## Diferencias PC vs Laptop vs Ally

| Aspecto | PC | Laptop | Ally |
|---------|-----|--------|------|
| Teclado | us altgr-intl | latam | latam (touchscreen + gamepad) |
| Monitores | 2 (1440p 180/280Hz) | 1 (1080p 144Hz) | 1 (1080p 120Hz, 7") |
| GPU | NVIDIA RTX 4070 | RTX 2060 + Intel UHD 630 | AMD RDNA 3 (integrada) |
| NVIDIA | open = true | open = true | N/A |
| Energía | power-profiles-daemon | TLP + undervolt + thermald | **HHD** (TDP 5-30W, fan, RGB, power button) |
| Cybersecurity tools | No | Sí | No |
| Network Hardened | No | Sí | Sí |
| Desktop | Niri + Noctalia | Niri + Noctalia | **Plasma 6** (touch-optimized) |
| Gaming Session | Steam en Niri | Steam en Niri | **Gamescope** (Steam Gaming Mode) |
| Virtual Keyboard | N/A | N/A | **Maliit** (KWin integration) |
| Session Switching | N/A | N/A | **SDDM + DBus script** (Gaming↔Desktop) |
| Kernel | CachyOS | CachyOS | CachyOS (ASUS Armoury nativo) |
| Sleep | deep (S3) | deep (S3) | **deep (mem_sleep_default=deep)** |
| Audio | PipeWire | PipeWire | **CS35L41 Smart Amp (SPI)** |
| Bluetooth | N/A | Sí | **MT7922 (Wi-Fi 6E + BT)** |

## Troubleshooting

- **Niri no inicia**: revisa `journalctl --user -u niri`
- **Noctalia no aparece**: `systemctl --user status noctalia`
- **Audio Audient**: script en `system/hardware/audient.nix` maneja suspend/resume
- **Teclado NuPhy**: reglas udev en `system/hardware/nuphy.nix`
- **LUKS no desbloquea con TPM**: `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --wipe-slot=X /dev/...` y re-enroll

### Ally-specific

- **HHD no inicia / TDP no aplica**: `journalctl -u hhd@lisandro` — verifica `acpi_call` cargado (`lsmod | grep acpi_call`)
- **Gamescope no arranca**: `journalctl --user -u steam-gamescope` — verifica `capSysNice` en `programs.gamescope`
- **Maliit no aparece**: `KWIN_IM_SHOW_ALWAYS=1` en `environment.variables` + `qtvirtualkeyboard` instalado
- **Audio CS35L41 silencioso**: firmware `cirrus/cs35l41-dsp1-spk-prot-*.wmfw` en `linux-firmware` + `alsa-firmware`
- **Bluetooth MT7922 no empareja**: `btmtk` firmware en `linux-firmware` + `bluez` + experimental enabled
- **Session switch falla**: `ally-session-switch <gaming|desktop>` manual + revisa `journalctl --user -u steam-session-switch`
- **Power button no suspende**: HHD powerbutton plugin (logind fallback) — revisa `journalctl -u hhd@lisandro`
- **RGB anillos no responde**: HHD controla `ally:rgb:joystick_rings` via LED class — `hhdctl get/set rgb.handheld.mode`
- **Suspend/resume high drain**: `mem_sleep_default=deep` en kernel params — verifica `cat /sys/power/mem_sleep` = `[deep]`
