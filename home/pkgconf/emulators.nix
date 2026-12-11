{ config, pkgs, ... }:

# Emuladores, cores de RetroArch, ES-DE y directorios de ROMs.
let
  # ES-DE resuelve %CORE_RETROARCH% a ~/.config/retroarch/cores, que no tiene todos los cores.
  coreDir = "${config.home.homeDirectory}/.config/retroarch/libretro";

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
          <command label="PCSX2 (Standalone)">%EMULATOR_PCSX2% -batch %ROM%</command>
          <platform>ps2</platform>
          <theme>ps2</theme>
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
}
