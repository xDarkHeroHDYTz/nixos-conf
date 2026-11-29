{
  pkgs,
  lib,
  ...
}:

let
  # Minimal com.steampowered.SteamOSManager1 implementation in Python
  # Provides session switching + power profile management for Steam Big Picture
  steamosManagerStub = pkgs.writers.writePython3 "steamos-manager-stub" {
    libraries = with pkgs.python3Packages; [ dbus-python pygobject3 ];
    doCheck = false;
  } (builtins.readFile ../../system/services/steam-session/steamos-manager-stub.py);

  # D-Bus activation files
  steamosManagerStubDbusService = pkgs.writeText "com.steampowered.SteamOSManager1.service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub}
    User=root
    SystemdService=steamos-manager-stub.service
  '';

  steamosManagerStubSessionService = pkgs.writeText "com.steampowered.SteamOSManager1.session-service" ''
    [D-BUS Service]
    Name=com.steampowered.SteamOSManager1
    Exec=${steamosManagerStub} --session
  '';

  steamosManagerStubDbus = pkgs.runCommand "steamos-manager-stub-dbus" { } ''
    install -Dm644 ${../../system/services/steam-session/com.steampowered.SteamOSManager1.conf} \
      "$out/share/dbus-1/system.d/com.steampowered.SteamOSManager1.conf"
    install -Dm644 ${steamosManagerStubDbusService} \
      "$out/share/dbus-1/system-services/com.steampowered.SteamOSManager1.service"
    install -Dm644 ${steamosManagerStubSessionService} \
      "$out/share/dbus-1/services/com.steampowered.SteamOSManager1.service"
  '';
in
{
  # --- CONTROLLER: Force Legion detection for ASUS N-KEY device ---
  services.udev.extraRules = lib.mkAfter ''
    # ASUS ROG Ally X built-in controller (N-KEY Device)
    SUBSYSTEM=="input", ATTRS{idVendor}=="0b05", ATTRS{idProduct}=="0001", \
      KERNEL=="event*", ENV{ID_INPUT_JOYSTICK}="1", ENV{ID_INPUT_GAMEPAD}="1", \
      ENV{SDL_GAMECONTROLLER}="1", \
      ENV{STEAM_CONTROLLER}="1", \
      ENV{SDL_GAMECONTROLLER_TYPE}="xbox360", \
      ENV{SDL_JOYSTICK_DEVICE}="/dev/input/event9"

    # hidraw access for SteamOS Manager / PowerStation
    KERNEL=="hidraw*", ATTRS{idVendor}=="0b05", ATTRS{idProduct}=="0001", \
      MODE="0660", GROUP="input", TAG+="uaccess"
  '';

  users.users.lisandro.extraGroups = lib.mkAfter [ "input" ];

  # --- MANGO HUD CONFIG + TOGGLE SCRIPT + DESKTOP ENTRY ---
  systemd.tmpfiles.rules = lib.mkAfter [
    # MangoHud config
    "d /home/lisandro/.config/mangohud 0755 lisandro users -"
    "w /home/lisandro/.config/mangohud/mangohud.cfg 0644 lisandro users -"
    "L+ /home/lisandro/.config/mangohud/mangohud.cfg - - - - <<'EOF'
# MangoHud config for ROG Ally X
# Toggle with MANGOHUD=1 or toggle script

position=0
font_size=24
background_alpha=128
text_color=0 255 0 255

gpu_stats=1
gpu_temp=1
gpu_load=1
gpu_core_clock=1
gpu_mem_clock=1
gpu_power=1
gpu_vram=1

cpu_stats=1
cpu_temp=1
cpu_load=1
cpu_core_clock=1
cpu_power=1

ram=1
swap=1

fps=1
frametime=1

engine_version=1
resolution=1

toggle_hud=Shift_R+F12
log_frame_data=Shift_R+F11

output_folder=/home/lisandro/.local/share/mangohud

media_player=1
battery=1
custom_text=ROG Ally X
EOF"

    # MangoHud toggle desktop entry
    "w /home/lisandro/.local/share/applications/mangohud-toggle.desktop 0644 lisandro users -"
    "L+ /home/lisandro/.local/share/applications/mangohud-toggle.desktop - - - - <<'EOF'
[Desktop Entry]
Type=Application
Name=MangoHud Toggle
Comment=Toggle MangoHud overlay on/off
Exec=mangohud-toggle toggle
Icon=utilities-system-monitor
Terminal=false
Categories=System;Utility;
StartupNotify=false
EOF"
  ];

  # Toggle script in PATH
  environment.systemPackages = with pkgs; [
    (pkgs.writeShellScriptBin "mangohud-toggle" ''
      #!/usr/bin/env bash
      # Toggle MangoHud on/off for the current session
      # Usage: mangohud-toggle [on|off|toggle]

      CONFIG="$${HOME}/.config/mangohud/mangohud.cfg"
      ACTION="$${1:-toggle}"

      if [ ! -f "$$CONFIG" ]; then
        echo "Config not found: $$CONFIG" >&2
        exit 1
      fi

      case "$$ACTION" in
        on)
          sed -i 's/^enable=.*/enable=1/' "$$CONFIG"
          notify-send "MangoHud" "Activado" -i mangohud
          ;;
        off)
          sed -i 's/^enable=.*/enable=0/' "$$CONFIG"
          notify-send "MangoHud" "Desactivado" -i mangohud
          ;;
        toggle|*)
          if grep -q '^enable=1' "$$CONFIG" 2>/dev/null; then
            sed -i 's/^enable=.*/enable=0/' "$$CONFIG"
            notify-send "MangoHud" "Desactivado" -i mangohud
          else
            sed -i 's/^enable=.*/enable=1/' "$$CONFIG"
            notify-send "MangoHud" "Activado" -i mangohud
          fi
          ;;
      esac
    '')
  ];
}