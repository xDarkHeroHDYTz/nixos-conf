{
  config,
  lib,
  pkgs,
  inputs,
  osConfig,
  ...
}:

# PengVIn empaquetado por su flake (rama unstable, requerida para NVIDIA en Nightly).
# NixOS no deja el ICD de NVIDIA en /usr/share/vulkan/icd.d, así que se apunta
# explícitamente al manifiesto de /run/opengl-driver.
let
  base = inputs.pengvin.packages.${pkgs.stdenv.hostPlatform.system}.pengvin;
  source = base.src;
  llvmDev = pkgs.llvm.dev;
  clang = pkgs.llvmPackages.clang-unwrapped;
  clangLib = clang.lib;
  # Nix separa las librerías de LLVM y Clang; Mesa las busca en el libdir de llvm-config.
  llvmLibs = pkgs.runCommand "pengvin-llvm-libs" { } ''
    mkdir -p $out/lib
    ln -s ${pkgs.llvm.lib}/lib/* $out/lib/
    ln -s ${clangLib}/lib/* $out/lib/
  '';
  # DLSS sobre NVK necesita libnvidia-ngx.so.1; en el arranque Nouveau no está en /run/opengl-driver.
  nvidiaLibs = osConfig.hardware.nvidia.package;
  llvmConfig = pkgs.writeShellScriptBin "llvm-config" ''
    if [ "''${1:-}" = "--libdir" ]; then
      echo ${llvmLibs}/lib
    else
      exec ${llvmDev}/bin/llvm-config "$@"
    fi
  '';
  # Herramientas que exige `pengvin setup` para compilar NVK (Mesa) en NixOS.
  pengvin = pkgs.writeShellScriptBin "pengvin" ''
    export PATH="${llvmConfig}/bin:${llvmDev}/bin:${clang}/bin:${pkgs.rust-bindgen}/bin:${pkgs.rust-cbindgen}/bin:${pkgs.spirv-tools}/bin''${PATH:+:$PATH}"
    export PKG_CONFIG_PATH="${pkgs.spirv-llvm-translator}/lib/pkgconfig:${pkgs.spirv-tools.dev}/lib/pkgconfig:${pkgs.elfutils.dev}/lib/pkgconfig''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
    export CPATH="${llvmDev}/include:${clang.dev}/include:${pkgs.spirv-llvm-translator}/include:${pkgs.spirv-tools.dev}/include:${pkgs.elfutils.dev}/include''${CPATH:+:$CPATH}"
    export LIBRARY_PATH="${llvmLibs}/lib:${clangLib}/lib:${pkgs.spirv-llvm-translator}/lib:${pkgs.spirv-tools.dev}/lib:${pkgs.elfutils.dev}/lib:${llvmDev}/lib''${LIBRARY_PATH:+:$LIBRARY_PATH}"
    export LD_LIBRARY_PATH="${llvmLibs}/lib:${clangLib}/lib:${pkgs.elfutils.out}/lib:${nvidiaLibs}/lib:/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    exec ${base}/bin/pengvin "$@"
  '';
  configFile = pkgs.writeText "pengvin-config.toml" ''
    # Copia inicial; PengVIn la modifica desde su interfaz.
    game = "/home/lisandro/Descargas/GTA VI/GTA6.Xbox.v1.0.2.1-CYBERLEEK"

    [display]
    fullscreen = true
    hdr = true

    [driver]
    vulkan = "nvk"
  '';
in
{
  home.packages = [ pengvin ];

  home.activation.pengvinConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e "${config.xdg.configHome}/PengVIn/config.toml" ]]; then
      install -Dm644 ${configFile} "${config.xdg.configHome}/PengVIn/config.toml"
    fi
  '';

  xdg.desktopEntries = {
    pengvin = {
      name = "PengVIn Launcher";
      comment = "Set up and run GTA VI";
      exec = "${pengvin}/bin/pengvin gui";
      icon = "pengvin";
      categories = [ "Game" ];
      terminal = false;
      settings.StartupWMClass = "pengvin";
    };
    pengvin-title = {
      name = "PengVIn Title";
      exec = "${pengvin}/bin/pengvin run";
      icon = "pengvin-title";
      noDisplay = true;
      terminal = false;
      settings.StartupWMClass = "pengvin-title";
    };
  };

  xdg.dataFile = {
    "icons/hicolor/256x256/apps/pengvin.png".source =
      "${source}/crates/pengvin-gui/assets/icon-256.png";
    "icons/hicolor/512x512/apps/pengvin.png".source =
      "${source}/crates/pengvin-gui/assets/icon-512.png";
    "icons/hicolor/256x256/apps/pengvin-title.png".source =
      "${source}/crates/pengvin-gui/assets/title-256.png";
    "icons/hicolor/512x512/apps/pengvin-title.png".source =
      "${source}/crates/pengvin-gui/assets/title-512.png";
  };
}
