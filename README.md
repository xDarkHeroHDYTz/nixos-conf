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
│       ├── configuration.nix # Entrada: imports, sesión, hardware e InputPlumber
│       ├── gaming.nix        # Gamescope, Steam Game Mode, teclas de volumen
│       ├── desktop.nix       # SDDM y paquetes Plasma
│       ├── hardware-configuration.nix
│       ├── lisandro.nix      # Home Manager + apps por defecto (ratón/táctil)
│       ├── theme.nix         # Stylix
│       ├── inputplumber/     # Perfiles y mapas del gamepad
│       └── volume-keys.sh    # Volumen en Game Mode (script con test)
├── home/                     # Módulos de usuario
│   ├── niri/
│   ├── pkgconf/
│   └── secrets/
├── system/                   # Módulos de sistema
│   ├── core/
│   ├── desktop/
│   ├── greeter/
│   ├── hardware/
│   └── services/
│       └── steam-session/    # Cambio Gaming/Desktop del Ally (D-Bus + scripts)
├── scripts/
│   └── deploy-ally.sh        # rsync + rebuild remoto del Ally
├── tests/
│   ├── session-switch-test.sh       # Cambio Gaming/Desktop con mocks
│   ├── volume-keys-test.sh          # Parser de teclas de volumen del Ally
│   └── steamos-manager-stub-test.py # Lógica de batería/perfiles sin D-Bus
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
# Ally (desde la PC):
scripts/deploy-ally.sh
```

`deploy-ally.sh` usa `~/.ssh/ally_temp` por defecto y sincroniza con `rsync --delete`, así que borra en el Ally los archivos que ya no existen en el repo. La primera vez, con el SSH del Ally todavía aceptando contraseña:

```bash
ssh-copy-id -i ~/.ssh/ally_temp.pub lisandro@192.168.68.124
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
# Actualizar inputs del flake (después commitear flake.lock)
nfu         # nix flake update --flake ~/.nixos-conf

# Rebuild
nrt         # nixos-rebuild test --flake ~/.nixos-conf#$HOST
nrs         # nixos-rebuild switch --flake ~/.nixos-conf#$HOST

# Limpieza
ncg         # nix-collect-garbage -d
nso         # nix-store --optimise -vv

# Ally desde la PC
scripts/deploy-ally.sh

# Con nh (recomendado): muestra diff, limpia generaciones viejas
nh os switch
```

## Pruebas

```bash
bash tests/session-switch-test.sh
bash tests/volume-keys-test.sh
python3 tests/steamos-manager-stub-test.py
```

Los tests mockean systemd, D-Bus y sysfs; no necesitan root ni hardware real.

## Hosts

| Host | CPU | GPU | Desktop |
|------|-----|-----|---------|
| pc | Ryzen | RTX 4070 (dedicada) | Niri + Noctalia |
| laptop | i7-8750H | RTX 2060 + Intel UHD 630 (Prime) | Niri + Noctalia |
| ally | AMD Ryzen Z1 Extreme (8C/16T) | AMD Radeon RDNA 3 (12 CU) | Plasma 6 (Desktop) + Gamescope (Gaming) |

## Características principales

- **WM**: Niri (scrollable-tiling) con Noctalia en PC/Laptop; Plasma 6 en el Ally.
- **Estilo**: Stylix (Gruvbox-warm en PC, Nord en Laptop y Ally).
- **Seguridad**: sops/age para secrets, SSH solo con clave en el Ally, firewall NixOS en las tres máquinas, firewalld con `nixos-fw-default` para redes confiables y `drop` por defecto en Laptop/Ally, DNS-over-TLS, LibreWolf hardened.
- **Extensiones**: LibreWolf usa el flake `firefox-addons` (mismo origen que NUR rycee) en vez de NUR completo.
- **Gaming**: Steam + WiVRn + gamemode + MangoHud + Proton (NVAPI, NTSync cuando el módulo está firmado).
- **Creatividad**: Artcraft suite (Photo/Film/CAD/Vector) vía MCP en OpenCode.
- **IA local**: Ollama con CUDA en la PC (`127.0.0.1:11434`). Laptop y Ally no lo importan.
- **Virtualización**: KVM/QEMU + VirGL + passthrough NVIDIA en PC/Laptop; `cgroup_device_acl` expone los nodos de render para aceleración 3D.
- **Sesión del Ally**: cambio Gaming/Desktop con rollback y reintento si falla `display-manager`.
- **Autoupgrade**: diario 05:00 (solo con AC), desde GitHub. Los inputs se actualizan con `nfu` y se commitea `flake.lock`; un flake remoto es de solo lectura, así que hay que pushear los cambios o las máquinas siguen con `main`.

## Diferencias PC vs Laptop vs Ally

| Aspecto | PC | Laptop | Ally |
|---------|-----|--------|------|
| Teclado | us altgr-intl | latam | latam (touchscreen + gamepad) |
| Monitores | 2 (1440p 180/280Hz) | 1 (1080p 144Hz) | 1 (1080p 120Hz, 7") |
| GPU | NVIDIA RTX 4070 | RTX 2060 + Intel UHD 630 | AMD RDNA 3 (integrada) |
| NVIDIA | open = true | open = true | N/A |
| Energía | power-profiles-daemon | TLP + undervolt + thermald | **PowerStation** (TDP/fan/RGB) + PPD |
| Cybersecurity tools | No | Sí | No |
| Network Hardened | No | Sí | Sí |
| Desktop | Niri + Noctalia | Niri + Noctalia | **Plasma 6** (touch-optimized) |
| Gaming Session | Steam en Niri | Steam en Niri | **Gamescope** (Steam Game Mode) |
| Virtual Keyboard | N/A | N/A | **SDDM qtvirtualkeyboard + plasma-keyboard** |
| Session Switching | N/A | N/A | **steamos-session-select** (Gaming↔Desktop) |
| Kernel | CachyOS | CachyOS | CachyOS (ASUS Armoury nativo) |
| Sleep | — | deep (S3) | deep (`mem_sleep_default=deep`) |
| Audio | PipeWire + Audient | PipeWire + Audient | **PipeWire + Audient** |
| Bluetooth | No (NuPhy USB) | Sí | Sí |

## Troubleshooting

- **Niri no inicia**: revisa `journalctl --user -u niri`
- **Noctalia no aparece**: `systemctl --user status noctalia`
- **Audio Audient**: `system/hardware/audient.nix` maneja suspend/resume del USB
- **Teclado NuPhy**: reglas udev en `system/hardware/nuphy.nix`
- **LUKS no desbloquea con TPM**: `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --wipe-slot=X /dev/...` y re-enroll

### Ally-specific

- **PowerStation no aplica TDP/fan/RGB**: `journalctl -u powerstation` — PowerStation usa ASUS WMI y `acpi_call`.
- **Gamescope no arranca**: `journalctl --user -u gamescope-session` — verifica `capSysNice` en `programs.gamescope`.
- **Teclado virtual no aparece**: SDDM usa `InputMethod=virtualkeyboard`; en Plasma están `qtvirtualkeyboard` y `plasma-keyboard`.
- **Session switch falla**: `steamos-session-select gaming` o `steamos-session-select desktop` a mano; logs con `journalctl -t steam-session-switch` y el unit `steamos-session-select@<target>.service`. Si falla el reinicio de `display-manager`, el script restaura la sesión anterior y reintenta una vez. El icono "Return to Gaming Mode" está en el menú y en el escritorio de Plasma.
- **Teclas de volumen no hacen nada**: solo actúan en Game Mode y el usuario debe estar en el grupo `input`; mantenerlas ~0.6 s salta al mínimo/máximo. El script es `hosts/ally/volume-keys.sh` y tiene test en `tests/volume-keys-test.sh`.
- **Power button no suspende**: logind usa `HandlePowerKey=suspend`; revisa `journalctl -u systemd-logind`.
- **Suspend/resume con mucho consumo**: `mem_sleep_default=deep` en kernel params — verifica `cat /sys/power/mem_sleep` = `[deep]`. El autosuspend USB se guarda antes de suspender y se restaura al volver; revisa `/sys/bus/usb/devices/*/power/control` si un dispositivo queda despierto.
- **Bluetooth no empareja**: revisa `dmesg | grep -i blue` y `systemctl status bluetooth`.
- **Deploy del Ally falla por SSH**: la config ya es solo-clave; instala `~/.ssh/ally_temp.pub` con `ssh-copy-id` mientras la contraseña siga activa.

## Mantenimiento

- `nix flake update` actualiza también el input `firefox-addons` (extensiones de LibreWolf).
- Los comentarios de código están en español; los nombres propios y términos técnicos se mantienen, y los `shortcut:` marcan límites conocidos y cuándo revisarlos.
