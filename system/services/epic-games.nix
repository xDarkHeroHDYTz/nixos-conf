{ pkgs, ... }:

let
  # 0.136.1 es más nueva que la de nixpkgs. La URL es flotante: cada release
  # de Epic rompe el hash; actualizarlo con el valor del error de build.
  epicGamesLauncher_0_136 = pkgs.stdenv.mkDerivation {
    pname = "epic-games-launcher";
    version = "0.136.1";

    src = pkgs.fetchurl {
      url = "https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.deb";
      hash = "sha256-m1TfvszvIi4EYTlvqCjqCHjLyVbA7vADZXxIzKGgXaI=";
    };

    nativeBuildInputs = [
      pkgs.dpkg
      pkgs.autoPatchelfHook
      pkgs.wrapGAppsHook3
    ];

    buildInputs =
      with pkgs;
      [
        webkitgtk_4_1
        libsoup_3
        gtk3
        glib
        glib-networking
        cairo
        gdk-pixbuf
        libx11
        dbus
        gsettings-desktop-schemas
        stdenv.cc.cc.lib
      ]
      ++ (with gst_all_1; [
        gst-plugins-base
        gst-plugins-good
        gst-plugins-bad
        gst-libav
      ]);

    # Cargadas con dlopen.
    runtimeDependencies = with pkgs; [
      libayatana-appindicator
      libGL
      libxi
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -r usr/{bin,lib,share} $out/
      rm -r $out/share/doc
      substituteInPlace $out/share/applications/epic-games-launcher.desktop \
        --replace-fail 'Exec=EpicGamesLauncher' 'Exec=epic-games-launcher'

      runHook postInstall
    '';
  };

  # GE-Proton necesita el mismo FHS que Steam.
  epicGamesLauncher = pkgs.steam.buildRuntimeEnv {
    inherit (epicGamesLauncher_0_136) pname version;
    extraPkgs =
      pkgs: with pkgs; [
        python3
        xrandr
        gamemode
        mangohud
        SDL2
        libxcomposite
        libxxf86vm
        libgcrypt
      ];
    extraEnv = {
      EGL_DISABLE_SELF_UPDATE = "1";
      PROTON_USE_WOW64 = "1";
    };
    runScript = "${epicGamesLauncher_0_136}/bin/EpicGamesLauncher";
    privateTmp = false;
    extraInstallCommands = ''
      mkdir -p $out/share
      ln -s ${epicGamesLauncher_0_136}/share/applications $out/share
      ln -s ${epicGamesLauncher_0_136}/share/icons $out/share
    '';
  };
in
{
  environment.systemPackages = [ epicGamesLauncher ];
}
