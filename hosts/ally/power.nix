{
  pkgs,
  lib,
  ...
}:

let
  # ACPI call module for ASUS WMI (TDP/fan control)
  acpiCallPkg = pkgs.linuxPackages_cachyos.acpi_call;
in
{
  # --- ACPI CALL MODULE ---
  boot.kernelModules = [
    "acpi_call"
    # Required by InputPlumber's iio source for the bmi323 IMU (gyro).
    "industrialio-configfs"
    "iio-trig-hrtimer"
    # Emulated controller (deck-uhid target) needs /dev/uhid.
    "uhid"
  ];
  boot.extraModulePackages = with pkgs; [ acpiCallPkg ];

  # --- INPUT PLUMBER (input routing/remapping) ---
  services.inputplumber = {
    enable = true;
    package = pkgs.inputplumber;
  };

  # InputPlumber hides grabbed source devices with setfacl; without acl in the
  # service PATH it fails to hide them.
  systemd.services.inputplumber.path = [ pkgs.acl ];

  # Replaces the stock ROG Ally X profile: mainline hid-asus is not recognized
  # by InputPlumber's rog_ally driver, and the deck-uhid target makes Steam
  # identify the pad as a Legion Go S (gyro + back buttons).
  environment.etc."inputplumber/devices.d/40-rog-ally-x.yaml".source =
    ./inputplumber/40-rog-ally-x.yaml;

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
}
