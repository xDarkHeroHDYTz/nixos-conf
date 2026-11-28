{ inputs, pkgs, ... }:

let
  usuario = "lisandro";

  # Single definition for the "Return to Gaming Mode" launcher, installed both
  # in the application menu and on the Plasma desktop. It must be executable:
  # KDE does not launch untrusted .desktop files from the desktop.
  returnToGaming = pkgs.writeTextFile {
    name = "return-to-gaming-mode.desktop";
    executable = true;
    text = ''
      [Desktop Entry]
      Type=Application
      Name=Return to Gaming Mode
      Comment=Cerrar la sesión de escritorio y volver a Steam Gaming Mode
      Exec=steamos-session-select gaming
      Icon=steam
      Terminal=false
      Categories=System;
    '';
  };
in
{
  imports = [
    # Program configurations
    ../../home/pkgconf/gaming-variables.nix
    ../../home/pkgconf/mangohud.nix
    ../../home/pkgconf/git.nix
    ../../home/pkgconf/terminal.nix
    ../../home/pkgconf/neovim.nix
    ../../home/pkgconf/xdg.nix
    ../../home/pkgconf/vesktop.nix

    # Secrets
    inputs.sops-nix.homeManagerModules.sops
    ../../home/secrets/secrets.nix
  ];

  home = {
    username = usuario;
    homeDirectory = "/home/${usuario}";
    stateVersion = "26.05";

    packages = with pkgs; [
      # --- GAMING ---
      faugus-launcher
      protonplus
      protontricks
      r2modman
      goverlay
      # Steam is system-level via programs.steam
      # Gamescope is system-level

      # --- TERMINAL & CLI ---
      ghostty
      zellij
      fish
      # neovim: se instala via programs.neovim.enable en terminal.nix (ver importación abajo)
      btop
      fastfetch
      lazygit
      cmatrix
      fetch
      p7zip
      tty-clock
      wiremix

      # --- FILE MANAGER (touch-friendly) ---
      nautilus
      file-roller

      # --- BROWSER ---
      librewolf

      # --- MEDIA ---
      mpv
      imv
      cliamp

      # --- SYSTEM ---
      ddcutil
      nvme-cli
      smartmontools
    ];

    # Icono en el escritorio de Plasma (Folder View) para volver a Gaming Mode.
    file."Escritorio/return-to-gaming-mode.desktop".source = returnToGaming;
  };

  # Misma entrada en el menú de aplicaciones.
  xdg.dataFile."applications/return-to-gaming-mode.desktop".source = returnToGaming;

  programs = {
    # --- GHOSTTY (Terminal) ---
    ghostty = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        command = "${pkgs.fish}/bin/fish --login";
        gtk-single-instance = true;
        window-decoration = false;
      };
    };

    # --- FISH SHELL ---
    fish = {
      enable = true;
      shellAliases = {
        nfu = "nix flake update --flake ~/.nixos-conf";
        nrt = "sudo nixos-rebuild test --flake ~/.nixos-conf#$hostname";
        nrs = "sudo nixos-rebuild switch --flake ~/.nixos-conf#$hostname";
        ncg = "sudo nix-collect-garbage -d";
        nso = "sudo nix-store --optimise -vv";
        gaming-mode = "steamos-session-select gaming";
        desktop-mode = "steamos-session-select desktop";
        tdp-status = "hhdctl get tdp.tdp.mode tdp.tdp.custom.tdp";
        tdp-balanced = "hhdctl set tdp.tdp.mode=balanced";
        tdp-performance = "hhdctl set tdp.tdp.mode=performance";
        tdp-quiet = "hhdctl set tdp.tdp.mode=quiet";
        tdp-custom = "hhdctl set tdp.tdp.mode=custom";
      };
      shellInit = ''
        set -g fish_greeting ""
      '';
    };

    # --- NEOVIM ---
    neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
    };

    # --- ZELLIJ (Terminal multiplexer) ---
    zellij = {
      enable = true;
    };

    # --- BTOP ---
    btop = {
      enable = true;
      package = pkgs.btop.override { cudaSupport = false; };
    };

    # --- DIRENV ---
    direnv = {
      enable = true;
      enableFishIntegration = true;
      nix-direnv.enable = true;
    };

    # --- LAZYGIT ---
    lazygit.enable = true;

    # --- MPV ---
    mpv.enable = true;

    # --- YT-DLP ---
    yt-dlp.enable = true;

    # --- GH (GitHub CLI) ---
    gh.enable = true;

    # --- IMV (Image viewer) ---
    imv.enable = true;
  };

  # --- XDG DIRECTORIES (Spanish) ---
  # Uses shared home/pkgconf/xdg.nix

  # NOTE: session switching lives in system/services/steam-session.nix. HHD is
  # a system service (hosts/ally/power.nix), so there is no per-user helper.
}
