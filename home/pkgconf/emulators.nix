{
  config,
  lib,
  pkgs,
  ...
}:

# Emuladores, cores de RetroArch, ES-DE y directorios de ROMs.
let
  homeDir = config.home.homeDirectory;
  romsDir = "${homeDir}/ROMs";

  # ES-DE resuelve %CORE_RETROARCH% a ~/.config/retroarch/cores, que no tiene todos los cores.
  coreDir = "${homeDir}/.config/retroarch/libretro";

  # Cores pedidos, PS1 restaurado y flycast para conservar Dreamcast.
  retroarch = pkgs.retroarch.withCores (
    cores: with cores; [
      beetle-psx-hw # requiere BIOS de PS1
      fceumm
      flycast # BIOS opcional
      gambatte
      mgba
      mupen64plus
      pcsx-rearmed
      snes9x
    ]
  );
in
{
  home.packages = with pkgs; [
    dolphin-emu
    es-de
    pcsx2 # requiere BIOS de PS2 (~/.config/PCSX2/bios)
    ppsspp
    retroarch # ruta de las BIOS (~/.config/retroarch/system/)
    retroarch-assets
    retroarch-joypad-autoconfig
    rpcs3 # requiere firmware/sistema de PS3 (https://www.playstation.com/en-us/support/hardware/ps3/system-software/)
    shadps4
  ];

  home.file = {
    # ES-DE busca cores acá, no en el perfil de Home Manager.
    ".config/retroarch/libretro".source = "${retroarch}/lib/retroarch/cores";

    # ES-DE elige el primer emulador disponible sin verificar el core hasta lanzar;
    # estos sistemas fuerzan el emulador que sí está instalado.
    "ES-DE/custom_systems/es_systems.xml".text = ''
      <?xml version="1.0"?>
      <systemList>
        <system>
          <name>nes</name>
          <fullname>Nintendo Entertainment System</fullname>
          <path>%ROMPATH%/nes</path>
          <extension>.nes .NES .fds .FDS .unf .UNF .unif .UNIF .7z .7Z .zip .ZIP</extension>
          <command label="FCEUmm">%EMULATOR_RETROARCH% -L ${coreDir}/fceumm_libretro.so %ROM%</command>
          <platform>nes</platform>
          <theme>nes</theme>
        </system>
        <system>
          <name>psx</name>
          <fullname>Sony PlayStation</fullname>
          <path>%ROMPATH%/psx</path>
          <extension>.bin .BIN .cbn .CBN .ccd .CCD .chd .CHD .cue .CUE .ecm .ECM .exe .EXE .img .IMG .iso .ISO .m3u .M3U .mdf .MDF .mds .MDS .minipsf .MINIPSF .pbp .PBP .psexe .PSEXE .psf .PSF .toc .TOC .z .Z .znx .ZNX .7z .7Z .zip .ZIP</extension>
          <command label="PCSX ReARMed">%EMULATOR_RETROARCH% -L ${coreDir}/pcsx_rearmed_libretro.so %ROM%</command>
          <command label="Beetle PSX HW (requiere BIOS)">%EMULATOR_RETROARCH% -L ${coreDir}/mednafen_psx_hw_libretro.so %ROM%</command>
          <platform>psx</platform>
          <theme>psx</theme>
        </system>
        <system>
          <name>ps2</name>
          <fullname>Sony PlayStation 2</fullname>
          <path>%ROMPATH%/ps2</path>
          <extension>.bin .BIN .chd .CHD .ciso .CISO .cso .CSO .desktop .dump .DUMP .elf .ELF .gz .GZ .m3u .M3U .mdf .MDF .img .IMG .iso .ISO .isz .ISZ .ngr .NRG .zso .ZSO</extension>
          <command label="PCSX2 (Standalone)">export SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1; if [ -S "$XDG_RUNTIME_DIR/gamescope-0" ]; then export WAYLAND_DISPLAY=gamescope-0 QT_QPA_PLATFORM=wayland; fi; exec %EMULATOR_PCSX2% -batch %ROM%</command>
          <platform>ps2</platform>
          <theme>ps2</theme>
        </system>
        <system>
          <name>ps3</name>
          <fullname>Sony PlayStation 3</fullname>
          <path>%ROMPATH%/ps3</path>
          <extension>.bin .BIN .elf .ELF .iso .ISO .m3u .M3U .pkg .PKG .ps3 .PS3 .rap .RAP .7z .7Z .zip .ZIP</extension>
          <command label="RPCS3 (Standalone)">%EMULATOR_RPCS3% --no-gui %ROM%</command>
          <platform>ps3</platform>
          <theme>ps3</theme>
        </system>
        <system>
          <name>ps4</name>
          <fullname>Sony PlayStation 4</fullname>
          <path>%ROMPATH%/ps4</path>
          <extension>.bin .BIN .desktop .ps4 .PS4</extension>
          <command label="shadPS4 eboot.bin (Standalone)">%EMULATOR_SHADPS4% %ROM%</command>
          <platform>ps4</platform>
          <theme>ps4</theme>
        </system>
        <system>
          <name>psp</name>
          <fullname>Sony PlayStation Portable</fullname>
          <path>%ROMPATH%/psp</path>
          <extension>.chd .CHD .cso .CSO .elf .ELF .iso .ISO .pbp .PBP .prx .PRX .7z .7Z .zip .ZIP</extension>
          <command label="PPSSPP (Standalone)">%EMULATOR_PPSSPP% %ROM%</command>
          <platform>psp</platform>
          <theme>psp</theme>
        </system>
        <system>
          <name>gc</name>
          <fullname>Nintendo GameCube</fullname>
          <path>%ROMPATH%/gc</path>
          <extension>.ciso .CISO .dff .DFF .dol .DOL .elf .ELF .gcm .GCM .gcz .GCZ .iso .ISO .json .JSON .m3u .M3U .rvz .RVZ .tgc .TGC .wad .WAD .wbfs .WBFS .wia .WIA .7z .7Z .zip .ZIP</extension>
          <command label="Dolphin (Standalone)">%INJECT%=%BASENAME%.esprefix %EMULATOR_DOLPHIN% -b -e %ROM%</command>
          <platform>gc</platform>
          <theme>gc</theme>
        </system>
        <system>
          <name>wii</name>
          <fullname>Nintendo Wii</fullname>
          <path>%ROMPATH%/wii</path>
          <extension>.ciso .CISO .dff .DFF .dol .DOL .elf .ELF .gcm .GCM .gcz .GCZ .iso .ISO .json .JSON .m3u .M3U .rvz .RVZ .tgc .TGC .wad .WAD .wbfs .WBFS .wia .WIA .7z .7Z .zip .ZIP</extension>
          <command label="Dolphin (Standalone)">%INJECT%=%BASENAME%.esprefix %EMULATOR_DOLPHIN% -b -e %ROM%</command>
          <platform>wii</platform>
          <theme>wii</theme>
        </system>
      </systemList>
    '';
  };

  # Las configs de los emuladores son mutables y viven fuera de Nix;
  # se parchean en cada switch para que apunten a su carpeta de ROMs.
  home.activation.emulatorRomPaths = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    export PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.gnused
        pkgs.crudini
        pkgs.jq
      ]
    }:$PATH

    pcsx2_ini="$HOME/.config/PCSX2/inis/PCSX2.ini"
    if [ -f "$pcsx2_ini" ]; then
      crudini --set "$pcsx2_ini" GameList RecursivePaths "${romsDir}/ps2"
    fi

    ppsspp_ini="$HOME/.config/ppsspp/PSP/SYSTEM/ppsspp.ini"
    if [ -f "$ppsspp_ini" ]; then
      crudini --set "$ppsspp_ini" General CurrentDirectory "${romsDir}/psp"
    fi

    retroarch_cfg="$HOME/.config/retroarch/retroarch.cfg"
    if [ -f "$retroarch_cfg" ]; then
      sed -i 's|^rgui_browser_directory = .*|rgui_browser_directory = "${romsDir}"|' "$retroarch_cfg"
    fi

    # Dolphin no crea el archivo hasta que se abre; se deja listo desde el principio.
    mkdir -p "$HOME/.config/dolphin-emu"
    dolphin_ini="$HOME/.config/dolphin-emu/Dolphin.ini"
    crudini --set "$dolphin_ini" General ISOPaths 2
    crudini --set "$dolphin_ini" General ISOPath0 "${romsDir}/gc"
    crudini --set "$dolphin_ini" General ISOPath1 "${romsDir}/wii"
    crudini --set "$dolphin_ini" General RecursiveISOPaths True

    # RPCS3 no tiene opción de carpeta: escanea ~/.config/rpcs3/games.
    mkdir -p "$HOME/.config/rpcs3/games"
    ln -sfn "${romsDir}/ps3" "$HOME/.config/rpcs3/games/ps3"
    rpcs3_cfg="$HOME/.config/rpcs3/config.yml"
    if [ -f "$rpcs3_cfg" ]; then
      sed -i 's|^  Use recursive scan: false$|  Use recursive scan: true|' "$rpcs3_cfg"
    fi

    shadps4_cfg="$HOME/.local/share/shadPS4/config.json"
    if [ -f "$shadps4_cfg" ]; then
      tmp="$(mktemp)"
      jq --arg p "${romsDir}/ps4" '.General.install_dirs = [{"enabled": true, "path": $p}]' "$shadps4_cfg" > "$tmp"
      cat "$tmp" > "$shadps4_cfg"
      rm -f "$tmp"
    fi
  '';
}
