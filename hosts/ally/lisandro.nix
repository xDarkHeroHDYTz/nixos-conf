{ inputs, pkgs, ... }:

let
  usuario = "lisandro";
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
  };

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
        gaming-mode = "ally-session-switch gaming";
        desktop-mode = "ally-session-switch desktop";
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

  # --- SYSTEMD USER SERVICES ---
  systemd.user.services = {
    # Ensure HHD starts after Steam in gaming mode
    "hhd-gaming" = {
      Unit = {
        Description = "HHD Gaming Mode Helper";
        After = [ "steam-gamescope.service" ];
        WantedBy = [ "steam-gamescope.service" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${pkgs.handheld-daemon}/bin/hhdctl set tdp.tdp.mode=balanced";
        RemainAfterExit = true;
      };
    };

    # Plasma virtual keyboard auto-start
    "maliit-keyboard" = {
      Unit = {
        Description = "Maliit Virtual Keyboard";
        After = [ "plasma-plasmashell.service" ];
        WantedBy = [ "graphical-session.target" ];
      };
      Service = {
        Type = "simple";
        ExecStart = "${pkgs.maliit-keyboard}/bin/maliit-server";
        Restart = "on-failure";
        Environment = "KWIN_IM_SHOW_ALWAYS=1";
      };
    };
  };
}
