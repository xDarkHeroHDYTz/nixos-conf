{
  pkgs,
  lib,
  config,
  ...
}:

let
  # ACPI call module for ASUS WMI (TDP/fan control)
  acpiCallPkg = pkgs.linuxPackages_cachyos.acpi_call;
in
{
  # --- ACPI CALL MODULE ---
  boot.kernelModules = [ "acpi_call" ];
  boot.extraModulePackages = with pkgs; [ acpiCallPkg ];

  # --- INPUT PLUMBER (input routing/remapping) ---
  services.inputplumber = {
    enable = true;
    package = pkgs.inputplumber;
  };

  # --- OPEN GAMEPAD UI ---
  programs.opengamepadui = {
    enable = true;
    package = pkgs.opengamepadui;
  };

  # --- POWERSTATION ---
  services.powerstation = {
    enable = true;
    package = pkgs.powerstation;
  };

  # --- POWER PROFILES DAEMON ---
  services.power-profiles-daemon = {
    enable = true;
  };

  # Disable conflicting services
  services.tlp.enable = lib.mkForce false;
  services.thermald.enable = lib.mkForce false;
  services.auto-epp.enable = lib.mkForce false;
  services.handheld-daemon.enable = lib.mkForce false;

  # --- UPOWER ---
  services.upower.enable = true;

  # --- LOGIND: power button → suspend ---
  services.logind = {
    settings.Login = {
      HandlePowerKey = "suspend";
      HandlePowerKeyLongPress = "poweroff";
      IdleAction = "suspend";
      IdleActionSec = "30min";
    };
  };

  # --- CPU / P-STATE ---
  # amd_pstate=active is set in kernel params (hosts/ally/configuration.nix)
  # PowerStation manages platform_profile via ASUS WMI

  # --- BATTERY / SUSPEND OPTIMIZATION ---
  powerManagement = {
    powerDownCommands = ''
      for dev in /sys/bus/usb/devices/*/power/control; do
        echo auto > "$dev" 2>/dev/null || true
      done
      iw dev wlan0 set power_save on 2>/dev/null || true
    '';
    resumeCommands = ''
      for dev in /sys/bus/usb/devices/*/power/control; do
        echo on > "$dev" 2>/dev/null || true
      done
    '';
  };

  # --- DECLARATIVE CONFIGS (merged tmpfiles) ---
  systemd.tmpfiles.rules = lib.mkAfter [
    # OpenGamepadUI config
    "d /etc/opengamepadui 0755 root root -"
    "d /etc/opengamepadui/profiles 0755 root root -"
    "w /etc/opengamepadui/config.yaml 0644 root root -"
    "L+ /etc/opengamepadui/config.yaml - - - - <<'EOF'
# OpenGamepadUI config for ROG Ally X (RC72LA)
general:
  language: es
  theme: dark
  start_minimized: false
  check_updates: true
  show_tray: true
  tray_minimize: true

# TDP profiles (W)
profiles:
  tdp:
    - name: Ahorrador
      tdp: 5
      cpu_boost: false
      gpu_clk: 300
      fan_profile: quiet
    - name: Equilibrado
      tdp: 17
      cpu_boost: true
      gpu_clk: 1600
      fan_profile: balanced
    - name: Rendimiento
      tdp: 30
      cpu_boost: true
      gpu_clk: 2200
      fan_profile: performance

# Fan curves
fan:
  profiles:
    - name: quiet
      curve:
        - [0, 0]
        - [50, 30]
        - [70, 60]
        - [90, 100]
    - name: balanced
      curve:
        - [0, 20]
        - [50, 50]
        - [70, 80]
        - [90, 100]
    - name: performance
      curve:
        - [0, 40]
        - [50, 70]
        - [70, 90]
        - [90, 100]

# RGB (Ally joystick rings)
rgb:
  enabled: true
  mode: static
  color: "''0080ff''"
  brightness: 128

# Power button
power_button:
  action: suspend
  long_press_action: poweroff

# InputPlumber integration
inputplumber:
  enabled: true
  profiles:
    - name: gaming
      devices:
        - 'usb-ASUSTeK_Computer_Inc._N-KEY_Device'
    - name: desktop
      devices:
        - 'usb-ASUSTeK_Computer_Inc._N-KEY_Device'

# Power profiles (exposed via PowerStation → power-profiles-daemon)
power_profiles:
  - name: power-saver
    tdp: 5
    cpu_boost: false
    platform_profile: low-power
  - name: balanced
    tdp: 17
    cpu_boost: true
    platform_profile: balanced
  - name: performance
    tdp: 30
    cpu_boost: true
    platform_profile: performance
EOF"

    # PowerStation config
    "d /etc/powerstation 0755 root root -"
    "w /etc/powerstation/config.yaml 0644 root root -"
    "L+ /etc/powerstation/config.yaml - - - - <<'EOF'
# PowerStation config for ROG Ally X (RC72LA)
platform:
  vendor: asus
  platform_profile:
    enabled: true
    profiles:
      low-power:
        tdp: 5
        cpu_boost: false
        fan_profile: quiet
      balanced:
        tdp: 17
        cpu_boost: true
        fan_profile: balanced
      performance:
        tdp: 30
        cpu_boost: true
        fan_profile: performance

power_profiles:
  - name: power-saver
    platform_profile: low-power
    tdp_limit: 5
    cpu_boost: false
  - name: balanced
    platform_profile: balanced
    tdp_limit: 17
    cpu_boost: true
  - name: performance
    platform_profile: performance
    tdp_limit: 30
    cpu_boost: true

# Expose via power-profiles-daemon D-Bus API
dbus:
  enabled: true
  service_name: org.freedesktop.PowerProfiles
EOF"
  ];
}