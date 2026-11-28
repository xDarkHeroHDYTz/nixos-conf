{
  pkgs,
  lib,
  config,
  ...
}:

{
  # --- HANDHELD DAEMON (HHD) ---
  # All-in-one: TDP control, fan curves, RGB, power button, Steam TDP slider integration
  # Replaces: InputPlumber, PowerStation, power-profiles-daemon, steam-powerbuttond
  services.handheld-daemon = {
    enable = true;
    package = pkgs.handheld-daemon;
    ui.enable = true;
    ui.package = pkgs.handheld-daemon-ui;

    adjustor = {
      enable = true;
      # ACPI Call module required for TDP control on ASUS
      loadAcpiCallModule = true;
    };

    # Run as the user for Steam integration
    user = "lisandro";
  };

  # Load acpi_call kernel module for HHD TDP control
  boot.kernelModules = [ "acpi_call" ];
  boot.extraModulePackages = with pkgs; [
    linuxPackages_cachyos.acpi_call
  ];

  # Disable conflicting power management services
  services.power-profiles-daemon.enable = lib.mkForce false;
  services.upower.enable = true; # Keep for battery reporting

  # TLP conflicts with HHD adjustor - disable
  services.tlp.enable = false;

  # thermald not needed - HHD handles thermal profiles via ASUS WMI
  services.thermald.enable = false;

  # --- CPU FREQUENCY / P-STATE ---
  # amd_pstate=active is set in kernel params (ally-hardware.nix)
  # HHD adjustor will manage platform_profile via ASUS WMI
  # Available profiles: low-power, balanced, performance

  # --- AUTO-EPP (optional fallback for CPU EPP) ---
  # Disabled since HHD adjustor manages power profiles
  services.auto-epp.enable = false;

  # --- BATTERY / SUSPEND OPTIMIZATION ---
  # mem_sleep_default=deep set in kernel params
  powerManagement = {
    # HHD handles suspend/resume hooks for controller/audio
    # Additional power-down commands for USB devices
    powerDownCommands = ''
      # Disable USB autosuspend for critical devices
      for dev in /sys/bus/usb/devices/*/power/control; do
        echo auto > "$dev" 2>/dev/null || true
      done
      # Ensure WiFi power save
      iw dev wlan0 set power_save on 2>/dev/null || true
    '';
    resumeCommands = ''
      # Re-enable performance on resume
      for dev in /sys/bus/usb/devices/*/power/control; do
        echo on > "$dev" 2>/dev/null || true
      done
    '';
  };

  # --- HHD DEFAULT STATE (declarative) ---
  # Create initial HHD config with sensible defaults for Ally X
  systemd.tmpfiles.rules = [
    "d /etc/hhd 0755 root root -"
    "d /etc/hhd/profiles 0755 root root -"
    "w /etc/hhd/state.yml 0644 root root -"
    "L+ /etc/hhd/state.yml - - - - <<'EOF'\n# HHD State for ROG Ally X (RC72LA)\nhhd:\n  settings:\n    tdp_enable: true\n    enforce_limits: true\n  steamos:\n    tdp_status: enabled\n    tdp_min: 5\n    tdp_default: 17\n    tdp_max: 30\n    tdp_set: true\n    gpu_status: disabled\n  http:\n    localhost: true\n    token: true\ntdp:\n  tdp:\n    mode: balanced\n  rgb:\n    handheld:\n      mode: static\n      color:\n        r: 0\n        g: 128\n        b: 255\n      brightness: 128\n  fan:\n    profile: balanced\n  powerbutton:\n    enabled: true\nEOF"
  ];

  # --- SYSTEMD INHIBITORS ---
  # Prevent sleep while gaming (GameMode handles this)
  systemd.services."hhd@lisandro".unitConfig = {
    # Runs after Steam starts
    After = [ "steam-gamescope.service" ];
    Wants = [ "steam-gamescope.service" ];
  };
}
