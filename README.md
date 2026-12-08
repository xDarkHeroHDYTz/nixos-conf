# Configuración NixOS

Configuración modular declarativa para tres hosts:
- **PC** (R7 5700X3D + RTX 4070)
- **Laptop** (i7-8750H + RTX 2060 + Intel UHD 630)
- **Ally** (ASUS ROG Ally X RC72LA - Ryzen Z1 Extreme + RDNA 3)

## Estructura

```
├── flake.nix
├── hosts/
│   ├── pc/          # PC: configuration.nix, hardware-configuration.nix, lisandro.nix, theme.nix
│   ├── laptop/      # Laptop: configuration.nix, hardware-configuration.nix, lisandro.nix, theme.nix
│   └── ally/        # Ally: config modular (gaming.nix, desktop.nix, inputplumber/, etc.)
├── home/            # Módulos usuario (niri/, pkgconf/, secrets/)
├── system/          # Módulos sistema (core/, desktop/, hardware/, services/)
├── tests/           # Tests con mocks (no requieren root/hardware)
└── wallpapers/
```

## Instalación rápida

```bash
# 1. Clonar
git clone https://github.com/xDarkHeroHDYTz/nixos-conf ~/.nixos-conf
cd ~/.nixos-conf

# 2. Hardware configuration (solo primera vez)
sudo cp /etc/nixos/hardware-configuration.nix hosts/pc/      # PC
sudo cp /etc/nixos/hardware-configuration.nix hosts/laptop/  # Laptop
sudo cp /etc/nixos/hardware-configuration.nix hosts/ally/    # Ally

# 3. Secrets (sops/age)
age-keygen -o ~/.config/sops/age/keys.txt
# Editar .sops.yaml con tu clave pública
nix-shell -p sops age
sops home/secrets/secrets.yaml

# 4. Rebuild
sudo nixos-rebuild switch --flake .#pc
sudo nixos-rebuild switch --flake .#laptop
sudo nixos-rebuild switch --flake .#ally
```

## Secure Boot + TPM2 (LUKS)

```bash
nix-shell -p sbctl
sudo sbctl create-keys
sudo sbctl enroll-keys --microsoft

sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/disk/by-uuid/<UUID_ROOT>
sbctl verify
```

## EACv2 (Easy Anti-Cheat) — Solo PC

Requisitos de firmware:
- **Secure Boot: Enabled**
- **TPM 2.0: Enabled** (Intel PTT / AMD fTPM)
- **IOMMU: Enabled** (Intel VT-d / AMD-Vi)

El módulo está en `hosts/pc/eac.nix` y se importa solo en PC. Usa:
- `chaotic.cachyos-eac` → systemd-boot firmado por CachyOS + kernel firmado `linuxPackages_cachyos-eac-bin`
- Especialización `eac` con kernel 7.3.x firmado, NVIDIA open + GSP, y Epic Games Launcher (Flatpak `com.epicgames.launcher`)

### Setup inicial (solo primera vez)

```bash
# 1. Desactivar Secure Boot en BIOS → Clear Secure Boot Keys → Setup Mode
# 2. En el sistema (Setup Mode activo):
sudo sbctl status           # Setup Mode: Enabled
sudo enroll-cachyos-eac     # Enrola CA de CachyOS en db
sudo sbctl status           # Setup Mode: Disabled, Vendor Keys: custom

# 3. BIOS → Secure Boot: Enabled → Guardar y salir
# 4. Con Secure Boot ON en firmware:
sudo sbctl status           # Setup Mode: Disabled, Secure Boot: Enabled
sudo nixos-rebuild boot --flake .#pc --install-bootloader

# 5. Reiniciar y elegir entrada (eac) en systemd-boot
```

### Verificación post-reboot

```bash
uname -r                              # 7.3.x-cachyos-eac (kernel firmado)
grep -o 'sysctl.kernel.kexec_load_disabled=1' /proc/cmdline
sysctl kernel.kexec_load_disabled     # 1
cat /sys/kernel/security/lockdown     # [integrity]
cat /sys/kernel/security/lsm          # landlock,lockdown,yama,integrity,bpf
```

### Flatpak Epic Games Launcher

El launcher nativo se autoactualiza y falla en NixOS; se usa el Flatpak:

```nix
services.flatpak.packages = [ "com.epicgames.launcher" ];
services.flatpak.overrides = {
  "com.epicgames.launcher".Context.filesystems = [ "/home/lisandro/Games" ];
};
```

Sin el override de `filesystems` el sandbox reporta ~15 GB (tmpfs) en vez del disco real.

### EAC Helper (si Fortnite no arranca)

```bash
# Descargar easyanticheat_eos_setup desde la guía de Epic
chmod +x easyanticheat_eos_setup
sudo ./easyanticheat_eos_setup install standalone
```

El servicio `easyanticheat_eos` ya está definido en la especialización EAC (vía `chaotic.cachyos-eac.service.enable`).

### Requisitos del kernel EAC (validados por el módulo)

El módulo comprueba que el kernel firmado tenga:
- `CONFIG_EFI_STUB`, `CONFIG_MODULES`, `CONFIG_MODULE_SIG`, `CONFIG_KEXEC_CORE`
- `CONFIG_SECURITYFS`, `CONFIG_SECURITY_LOCKDOWN_LSM`, `CONFIG_SECURITY_LANDLOCK`
- `CONFIG_SECURITY_YAMA`, `CONFIG_INTEGRITY`, `CONFIG_BPF_LSM`
- `CONFIG_INTEL_IOMMU` o `CONFIG_AMD_IOMMU`
- `CONFIG_TCG_TPM`

Si falta alguno, la evaluación falla con `assertions`.

### Notas

- **Solo PC**: laptop y Ally usan lanzaboote y kernel base CachyOS sin EAC.
- **NVIDIA**: en la especialización EAC se fuerza `hardware.nvidia.open = true` + `gsp.enable = true` (módulos firmados `stable`).
- **Secure Boot**: el hook `boot.loader.systemd-boot.extraInstallCommands` firma los kernels base con `sbctl`; el kernel EAC ya viene firmado por CachyOS.
- **No mezclar**: no firmes el kernel/loader EAC con `sbctl`; usa solo `enroll-cachyos-eac` para la CA.

## Comandos útiles

```bash
nfu         # nix flake update --flake ~/.nixos-conf
nrt         # nixos-rebuild test --flake ~/.nixos-conf#$HOST
nrs         # nixos-rebuild switch --flake ~/.nixos-conf#$HOST
ncg         # nix-collect-garbage -d
nso         # nix-store --optimise -vv
nh os switch  # Con nh: diff + limpieza generaciones
```

## Pruebas

```bash
bash tests/session-switch-test.sh
bash tests/volume-keys-test.sh
bash tests/steam-session-scripts-test.sh
nix shell nixpkgs#gcc -c bash tests/night-temperature-test.sh
nix shell nixpkgs#gcc -c bash tests/night-mode-bridge-test.sh
bash tests/nvidia-rtd3-test.sh
nix-shell -p python3 --run "python3 tests/steamos-manager-stub-test.py"
nix shell nixpkgs#niri -c bash tests/niri-config-test.sh
bash tests/noctalia-plugins-test.sh   # requiere NOCTALIA_BIN/NOCTALIA_CONFIG
```

## Hosts

| Host | CPU | GPU | Desktop |
|------|-----|-----|---------|
| pc | R7 5700X3D | RTX 4070 | Niri + Noctalia |
| laptop | i7-8750H | RTX 2060 + Intel UHD 630 | Niri + Noctalia |
| ally | AMD Z1 Extreme | AMD RDNA 3 | Plasma 6 / Gamescope |

## Diferencias clave

| Aspecto | PC | Laptop | Ally |
|---------|-----|--------|------|
| Teclado | us altgr-intl | latam | latam (touch + gamepad) |
| Monitores | 2 (1440p 180/280Hz) | 1 (1080p 144Hz) | 1 (1080p 120Hz, 7") |
| GPU | NVIDIA 4070 | RTX 2060 + iGPU | AMD RDNA 3 (iGPU) |
| Energía | PPD | TLP + undervolt + thermald | PowerStation + PPD |
| Desktop | Niri | Niri | Plasma 6 (touch) |
| Gaming | Steam en Niri | Steam en Niri | Gamescope (Game Mode) |
| Kernel | CachyOS | CachyOS | CachyOS (ASUS WMI) |
| Sleep | — | deep (S3) | deep |
| Bluetooth | No | Sí | Sí |

## Características principales

- **WM**: Niri (scrollable-tiling) + Noctalia (PC/Laptop); Plasma 6 (Ally Desktop) / Gamescope (Ally Gaming)
- **Tema**: Stylix (OLED Warm, Nord Laptop, Nord Ally)
- **Seguridad**: sops/age, SSH solo clave (Ally), firewall NixOS, firewalld, DoT, LibreWolf hardened
- **Gaming**: Steam + WiVRn + gamemode + MangoHud + Proton (NVAPI, NTSync)
- **Creatividad**: Artcraft suite vía MCP en OpenCode
- **IA local**: Ollama + CUDA en PC (`127.0.0.1:11434`)
- **Virtualización**: KVM/QEMU + VirGL + passthrough NVIDIA (PC/Laptop)
- **Ally**: Sesión Gaming↔Desktop con rollback/reintento (`steamos-session-select`)

## Troubleshooting

- **Niri**: `journalctl --user -u niri`
- **Noctalia**: `systemctl --user status noctalia`
- **Audio Audient**: `system/hardware/audient.nix`
- **Teclado NuPhy**: `system/hardware/nuphy.nix`
- **LUKS + TPM**: `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --wipe-slot=X /dev/...`

### Ally

- **PowerStation**: `journalctl -u powerstation` (usa ASUS WMI + acpi_call)
- **Gamescope**: `journalctl --user -u gamescope-session` (verifica `capSysNice`)
- **Teclado virtual**: SDDM `InputMethod=virtualkeyboard` + `qtvirtualkeyboard` + `plasma-keyboard`
- **Session switch**: `steamos-session-select gaming|desktop`; logs: `journalctl -t steam-session-switch`
- **Volumen**: Solo en Game Mode, grupo `input`, hold ~0.6s para min/max; test: `tests/volume-keys-test.sh`
- **Suspend**: `mem_sleep_default=deep`; verifica `cat /sys/power/mem_sleep` = `[deep]`
- **SSH**: Config solo-clave (Ally). En una instalación nueva, primero `net_trust` en la Ally y copiá la clave desde consola/USB; `ssh-copy-id` no sirve porque la autenticación por contraseña está desactivada.

## Mantenimiento

- `nix flake update` actualiza también `firefox-addons` (extensiones LibreWolf)
- Commitear `flake.lock` tras `nfu`; inputs remotos son read-only
- Comentarios en español; `shortcut:` marca límites conocidos
