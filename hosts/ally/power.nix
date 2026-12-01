{
  pkgs,
  lib,
  ...
}:

let
  # ACPI call module for ASUS WMI (TDP/fan control)
  acpiCallPkg = pkgs.linuxPackages_cachyos.acpi_call;

  # Upstream's rog_ally driver only accepts the out-of-tree asus_rog_ally /
  # asus_ally_hid driver and opens the rumble interface only on models with
  # haptic triggers. Mainline hid-asus binds the Ally as "asus", and the Ally X
  # (RC72LA) has rumble motors without trigger motors, so neither check passes.
  # shortcut: drop the patch once InputPlumber accepts mainline hid-asus and
  # opens interface 05 on every ROG Ally model.
  inputplumber = pkgs.inputplumber.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./inputplumber/rog-ally-rumble.patch ];
  });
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
  boot.extraModulePackages = [ acpiCallPkg ];

  # --- INPUT PLUMBER (input routing/remapping) ---
  services.inputplumber = {
    enable = true;
    package = inputplumber;
  };

  # InputPlumber hides grabbed source devices with setfacl; without acl in the
  # service PATH it fails to hide them.
  systemd.services.inputplumber.path = [ pkgs.acl ];

  # Replaces the stock ROG Ally X profile: mainline hid-asus is not recognized
  # by InputPlumber's rog_ally driver, and the deck-uhid target makes Steam
  # identify the pad as a Legion Go S (gyro + back buttons).
  environment.etc."inputplumber/devices.d/40-rog-ally-x.yaml".source =
    ./inputplumber/40-rog-ally-x.yaml;

  # Steam aplica el layout de Legion Go S al PID emulado; este mapa reenvía
  # cada botón físico al bit HID que Steam muestra con ese nombre.
  environment.etc."inputplumber/capability_maps.d/ally-gos-layout.yaml".source =
    ./inputplumber/ally-gos-layout.yaml;

  # Mapa V2 a nivel de source evdev: el botón X emite BTN_C, que InputPlumber
  # ignora, y debe convertirse en West para el layout de Legion Go S.
  environment.etc."inputplumber/capability_maps.d/ally-gos-evdev.yaml".source =
    ./inputplumber/ally-gos-evdev.yaml;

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
  # amd_pstate=active is set in kernel params (hosts/ally/configuration.nix).
  # PowerStation handles TDP/fan via ASUS WMI; PPD exposes profiles to Steam.

  # --- BATTERY / SUSPEND OPTIMIZATION ---
  powerManagement = {
    # Save the current autosuspend setting before forcing devices to sleep, so
    # resume restores it instead of leaving every USB device permanently on.
    powerDownCommands = ''
      : > /run/usb-power-control.state
      for dev in /sys/bus/usb/devices/*/power/control; do
        [ -e "$dev" ] || continue
        printf '%s %s\n' "$dev" "$(cat "$dev")" >> /run/usb-power-control.state
        echo auto > "$dev" 2>/dev/null || true
      done
      iw dev wlan0 set power_save on 2>/dev/null || true
    '';
    resumeCommands = ''
      if [ -r /run/usb-power-control.state ]; then
        while read -r dev value; do
          [ -e "$dev" ] && echo "$value" > "$dev" 2>/dev/null || true
        done < /run/usb-power-control.state
      fi
    '';
  };
}
