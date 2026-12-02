{ pkgs, ... }:

# Paquetes y programas comunes a pc y laptop (escritorio niri).
{
  home.packages = with pkgs; [
    # --- DESARROLLO Y LENGUAJES ---
    nil
    nixd

    # --- GAMING ---
    faugus-launcher
    hydralauncher
    pcsx2
    prismlauncher
    protonplus
    protontricks
    r2modman
    retroarch-assets
    retroarch-joypad-autoconfig

    # --- MULTIMEDIA (AUDIO, VIDEO, IMAGEN Y EDICIÓN) ---
    audacity
    blender
    cadcraft
    cliamp
    designcraft
    effectcraft
    exiftool
    ffmpeg
    filmcraft
    lightcraft
    photocraft
    rembg
    soundcraft
    vectorcraft

    # --- PRODUCTIVIDAD, GESTIÓN Y UTILIDADES ---
    gnome-calculator
    gnome-disk-utility
    libreoffice

    # --- TERMINAL Y PRODUCTIVIDAD CLI ---
    cmatrix
    fetch
    p7zip
    tty-clock
    wiremix

    # --- OVERRIDES ---
    (roomeqwizard.overrideAttrs (oldAttrs: {
      nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
      postInstall = (oldAttrs.postInstall or "") + ''
        wrapProgram $out/bin/roomeqwizard \
          --set _JAVA_AWT_WM_NONREPARENTING 1 \
          --add-flags "-Dsun.uiScale=1.0" \
          --add-flags "-Dsun.java2d.opengl=false"
      '';
    }))
  ];

  programs = {
    btop.enable = true;
    cava.enable = true;
    lazygit.enable = true;
    mpv.enable = true;
    obsidian.enable = true;
    zathura.enable = true;
    aria2.enable = true;
    gh.enable = true;
    imv.enable = true;
    yt-dlp.enable = true;
    obs-studio.enable = true;
  };

  xdg.mimeApps.defaultApplications = {
    "video/mp4" = [ "mpv.desktop" ];
    "video/x-matroska" = [ "mpv.desktop" ];
    "video/webm" = [ "mpv.desktop" ];
    "video/quicktime" = [ "mpv.desktop" ];
    "audio/mpeg" = [ "mpv.desktop" ];
    "audio/flac" = [ "mpv.desktop" ];
    "audio/wav" = [ "mpv.desktop" ];
    "audio/ogg" = [ "mpv.desktop" ];
    "audio/x-wav" = [ "mpv.desktop" ];
  };
}
