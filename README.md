# Configuración NixOS

Configuración modular declarativa para tres hosts:
- **PC** (R7 5700X3D + RTX 4070)
- **Laptop** (i7-8750H + RTX 2060 + Intel UHD 630)
- **Ally** (ASUS ROG Ally X RC72LA - Ryzen Z1 Extreme + RDNA 3)

## Estructura

```
├── flake.nix
├── hosts/
│   ├── pc/          # configuration, hardware, users, lisandro, desktop, theme, models
│   ├── laptop/      # igual que pc + nvidia-rtd3.nix/.sh
│   └── ally/        # configuration, users, lisandro, desktop, gaming, theme, inputplumber/, scripts
├── home/            # Módulos usuario (umbriel/, pkgconf/, secrets/)
├── system/          # Módulos sistema (core/, desktop/, hardware/, services/)
├── tests/           # Tests con mocks (no requieren root/hardware)
└── assets/
```

Cada host define `host.primaryUser` en `hosts/<host>/users.nix`; los módulos y tests que necesitan un usuario humano lo leen de ahí.

## Instalación rápida

```bash
# 1. Clonar
git clone https://github.com/xDarkHeroHDYTz/nixos-conf ~/.nixos-conf
cd ~/.nixos-conf

# 2. Configuración de hardware (solo primera vez)
sudo cp /etc/nixos/hardware-configuration.nix hosts/pc/      # PC
sudo cp /etc/nixos/hardware-configuration.nix hosts/laptop/  # Laptop
sudo cp /etc/nixos/hardware-configuration.nix hosts/ally/    # Ally

# 3. Secretos (sops/age)
mkdir -p ~/.config/sops/age
nix shell nixpkgs#age -c age-keygen -o ~/.config/sops/age/keys.txt
# Editar home/secrets/.sops.yaml con tu clave pública
nix shell nixpkgs#sops -c sops --config home/secrets/.sops.yaml home/secrets/secrets.yaml

# 4. Rebuild
sudo nixos-rebuild switch --flake .#pc
sudo nixos-rebuild switch --flake .#laptop
sudo nixos-rebuild switch --flake .#ally

# 5. Contraseña Samba (PC/Laptop; carpeta compartida con las VMs)
sudo smbpasswd -a <usuario>
```

## Secure Boot + TPM2 (LUKS)

```bash
nix shell nixpkgs#sbctl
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

El módulo está en `system/core/eac.nix` y se importa solo en PC. Usa:
- `chaotic.cachyos-eac` → systemd-boot firmado por CachyOS + kernel firmado `linuxPackages_cachyos-eac-bin`
- Especialización `eac` con kernel 7.3.x firmado, NVIDIA open + GSP, y Epic Games Launcher nativo (`.deb` envuelto con Steam runtime, no Flatpak)

### Configuración inicial (solo primera vez)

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

### Verificación tras reiniciar

```bash
uname -r                              # 7.3.x-cachyos-eac (kernel firmado)
grep -o 'sysctl.kernel.kexec_load_disabled=1' /proc/cmdline
sysctl kernel.kexec_load_disabled     # 1
cat /sys/kernel/security/lockdown     # [integrity]
cat /sys/kernel/security/lsm          # landlock,lockdown,yama,integrity,bpf
```

### Epic Games Launcher

En PC se empaqueta el `.deb` oficial 0.136.1 y se envuelve con el runtime de
Steam para GE-Proton (`system/services/epic-games.nix`). No usa Flatpak ni el
launcher nativo sin envolver, porque se autoactualiza y falla en NixOS.

Flatpak solo instala `org.vinegarhq.Sober` para Roblox (`system/services/flatpak.nix`).

### Asistente EAC (si Fortnite no arranca)

```bash
# Descargar easyanticheat_eos_setup desde la guía de Epic
chmod +x easyanticheat_eos_setup
sudo ./easyanticheat_eos_setup install standalone
```

El servicio `easyanticheat_eos` ya está definido en la especialización EAC (vía `chaotic.cachyos-eac.service.enable`).

### Requisitos del kernel EAC

El kernel firmado de CachyOS incluye:
- `CONFIG_EFI_STUB`, `CONFIG_MODULES`, `CONFIG_MODULE_SIG`, `CONFIG_KEXEC_CORE`
- `CONFIG_SECURITYFS`, `CONFIG_SECURITY_LOCKDOWN_LSM`, `CONFIG_SECURITY_LANDLOCK`
- `CONFIG_SECURITY_YAMA`, `CONFIG_INTEGRITY`, `CONFIG_BPF_LSM`
- `CONFIG_INTEL_IOMMU` o `CONFIG_AMD_IOMMU`
- `CONFIG_TCG_TPM`

El módulo local no valida estas opciones; las aporta el kernel de CachyOS.

### Notas

- **Solo PC**: laptop y Ally usan lanzaboote y kernel base CachyOS sin EAC.
- **NVIDIA**: en la especialización EAC se fuerza `hardware.nvidia.open = true` + `gsp.enable = true` (módulos firmados `stable`).
- **Secure Boot**: el hook `boot.loader.systemd-boot.extraInstallCommands` firma los kernels base con `sbctl`; el kernel EAC ya viene firmado por CachyOS.
- **No mezclar**: no firmes el kernel/loader EAC con `sbctl`; usa solo `enroll-cachyos-eac` para la CA.

## Comandos útiles

```bash
nfu         # nix flake update --flake ~/.nixos-conf
nrt         # sudo nixos-rebuild test --flake ~/.nixos-conf#$hostname
nrs         # sudo nixos-rebuild switch --flake ~/.nixos-conf#$hostname
ncg         # sudo nix-collect-garbage -d
nso         # sudo nix-store --optimise -vv
nh os switch  # Con nh: diff + limpieza generaciones
```

## Pruebas

```bash
bash tests/session-switch-test.sh
bash tests/inputplumber-targets-test.sh
bash tests/volume-keys-test.sh
bash tests/steam-session-scripts-test.sh
nix shell nixpkgs#gcc -c bash tests/night-mode-bridge-compile-test.sh
bash tests/audient-test.sh
nix shell nixpkgs#fish -c bash tests/network-functions-test.sh
bash tests/nvidia-rtd3-test.sh
nix shell nixpkgs#python3 -c "python3 tests/steamos-manager-stub-test.py"
nix shell nixpkgs#umbriel -c bash tests/umbriel-config-test.sh
nix shell nixpkgs#python3 -c bash tests/librewolf-ubo-merge-test.sh
nix shell nixpkgs#crudini nixpkgs#jq nixpkgs#gawk -c bash tests/emulator-rom-paths-test.sh
bash tests/noctalia-plugins-test.sh   # opcional: NOCTALIA_HOST=laptop
```

`TEST_HOST`, `UMBRIEL_HOST` y `NOCTALIA_HOST` eligen el host (por defecto `pc`). `TEST_USER`, `UMBRIEL_USER` y `NOCTALIA_USER` sobreescriben el usuario.

## Hosts

| Host | CPU | GPU | Desktop |
|------|-----|-----|---------|
| pc | R7 5700X3D | RTX 4070 | Umbriel + Noctalia |
| laptop | i7-8750H | RTX 2060 + Intel UHD 630 | Umbriel + Noctalia |
| ally | AMD Z1 Extreme | AMD RDNA 3 | Plasma 6 / Gamescope |

## Diferencias clave

| Aspecto | PC | Laptop | Ally |
|---------|-----|--------|------|
| Teclado | us altgr-intl | latam | latam (touch + gamepad) |
| Monitores | 2 (1440p 180/280Hz) | 1 (1080p 144Hz) | 1 (1080p 120Hz, 7") |
| GPU | NVIDIA 4070 | RTX 2060 + iGPU | AMD RDNA 3 (iGPU) |
| Energía | PPD | TLP + undervolt + thermald | PowerStation + PPD |
| Desktop | Umbriel | Umbriel | Plasma 6 (touch) |
| Greeter | Noctalia Greeter | Noctalia Greeter | SDDM |
| Gaming | Steam en Umbriel | Steam en Umbriel | Gamescope (Game Mode) |
| Kernel | CachyOS | CachyOS | CachyOS (ASUS WMI) |
| Suspensión | — | deep (S3) | deep |
| Bluetooth | No | Sí | Sí |

## Características principales

- **WM**: Umbriel (scrollable-tiling) + Noctalia (PC/Laptop); Plasma 6 (Ally Desktop) / Gamescope (Ally Gaming)
- **Greeter**: Noctalia Greeter sobre greetd (PC/Laptop); SDDM (Ally)
- **Archivos**: Luciole + File Roller (PC/Laptop); Dolphin (Ally)
- **Tema**: Stylix (OLED Warm, Nord Laptop, Nord Ally)
- **Seguridad**: sops/age (Home Manager), SSH solo clave (todos los hosts), firewall NixOS, firewalld + DoT (Laptop/Ally), LibreWolf reforzado
- **Gaming**: Steam + WiVRn + gamemode + MangoHud + Proton (NVAPI, NTSync)
- **Creatividad**: Artcraft suite vía MCP en OpenCode
- **IA local**: Ollama + CUDA en PC y Laptop (`127.0.0.1:11434`)
- **Virtualización**: KVM/QEMU + VirGL/Venus con aceleración NVIDIA (PC/Laptop); `seccomp_sandbox = 0` aplica a todas las VMs, usar solo VMs confiables
- **Ally**: Sesión Gaming↔Desktop con reversión/reintento (`steamos-session-select`)

## Solución de problemas

- **Umbriel**: `journalctl --user -u umbriel -b` (o `systemctl --user status umbriel`; el greeter lo inicia vía `start-umbriel`)
- **Greeter (Umbriel)**: `journalctl -u greetd` (PC/Laptop); `journalctl -u sddm` (Ally)
- **Noctalia**: `journalctl --user -b` (arranca por autostart dentro de Umbriel, sin unidad systemd propia)
- **Audio Audient**: `system/hardware/audient.nix`
- **Teclado NuPhy**: `system/hardware/nuphy.nix`
- **LUKS + TPM**: `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --wipe-slot=X /dev/...`

### Ally

- **PowerStation**: `journalctl -u powerstation` (usa ASUS WMI + acpi_call)
- **Gamescope**: `journalctl --user -u gamescope-session` (verifica `capSysNice`)
- **Teclado virtual**: SDDM `InputMethod=virtualkeyboard` + `qtvirtualkeyboard` + `plasma-keyboard`
- **Session switch**: `steamos-session-select gaming|desktop`; logs: `journalctl -t steam-session-switch`
- **Volumen**: Solo en Game Mode, grupo `input`, mantener ~0.6s para mínimo/máximo; test: `tests/volume-keys-test.sh`
- **Suspensión**: `mem_sleep_default=deep`; verifica `cat /sys/power/mem_sleep` = `[deep]`
- **SSH**: Config solo-clave (todos los hosts). En una instalación nueva en Laptop/Ally, primero `net_trust` en el host y copiá la clave desde consola/USB; `ssh-copy-id` no sirve porque la autenticación por contraseña está desactivada. PC no usa firewalld con zona `drop`.

## Mantenimiento

- `nix flake update` actualiza también `firefox-addons` (extensiones LibreWolf)
- Commitear `flake.lock` tras `nfu`; inputs remotos son read-only
- Comentarios en español; `shortcut:` marca límites conocidos
