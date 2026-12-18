{
  config,
  pkgs,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag;
in
{
  home.sessionVariables.TERMINAL = "ghostty";

  programs = {
    ghostty = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        background-blur = true;
        command = "${pkgs.fish}/bin/fish --login";
        gtk-single-instance = true;
        keybind = [
          # Navegación de splits con HJKL (igual que Umbriel y Neovim)
          "ctrl+shift+h=goto_split:left"
          "ctrl+shift+j=goto_split:down"
          "ctrl+shift+k=goto_split:up"
          "ctrl+shift+l=goto_split:right"
          # Gestión de splits y configuración
          "ctrl+shift+z=toggle_split_zoom"
          "ctrl+shift+x=close_surface"
          "ctrl+shift+r=reload_config"
          # Terminal desplegable
          "ctrl+shift+space=toggle_quick_terminal"
        ];
      };
    };

    fish = {
      enable = true;
      shellAliases = {
        nfu = "nix flake update --flake ~/.nixos-conf";
        nrt = "sudo nixos-rebuild test --flake ~/.nixos-conf#$hostname";
        nrs = "sudo nixos-rebuild switch --flake ~/.nixos-conf#$hostname";
        ncg = "sudo nix-collect-garbage -d";
        nso = "sudo nix-store --optimise -vv";
        ytpl-dl = "yt-dlp -x --audio-format mp3 --audio-quality 0 --embed-thumbnail --embed-metadata -o \"${config.xdg.userDirs.music}/%(playlist)s/%(title)s.%(ext)s\"";
      };
      shellInit = ''
        set -g fish_greeting ""
      '';
    };

    direnv = {
      enable = true;
      enableFishIntegration = true;
      nix-direnv.enable = true;
    };

    starship = {
      enable = true;
      enableBashIntegration = false;
      enableFishIntegration = true;
      settings = {
        "$schema" = "https://starship.rs/config-schema.json";
        format = "$cmd_duration$hostname$directory$git_branch$git_status$git_state$fill$c$cpp$python$lua$conda$docker_context$nodejs$rust$golang$package$memory_usage$line_break$character";
        add_newline = true;
        scan_timeout = 10;
        character = {
          success_symbol = "[❯](${c.base0D})";
          error_symbol = "[❯](${c.base08})";
          vimcmd_symbol = "[❮](${c.base0B})";
        };
        directory = {
          truncation_length = 3;
          truncate_to_repo = true;
          fish_style_pwd_dir_length = 4;
          style = "fg:${c.base00} bg:${c.base0D}";
          format = "[](${c.base0D})[ $path]($style)[](${c.base0D})";
        };
        cmd_duration = {
          min_time = 1000;
          style = "fg:${c.base00} bg:${c.base0C}";
          format = "[](${c.base0C})[󰔛 $duration]($style)[](${c.base0C})";
        };
        git_branch = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0E}";
          format = "[](${c.base0E})[$symbol$branch]($style)[](${c.base0E})";
        };
        git_status = {
          style = "fg:${c.base00} bg:${c.base0A}";
          format = "[](${c.base0A})[ $all_status$ahead_behind ]($style)[](${c.base0A})";
          conflicted = "⚔ ";
          ahead = "↑$count ";
          behind = "↓$count ";
          diverged = "↕ ";
          up_to_date = "✓ ";
          untracked = "$count ";
          modified = "$count ";
          staged = "$count ";
          deleted = "$count ";
          renamed = "󰑕$count ";
          stashed = "󰏗 ";
        };
        git_state = {
          format = "[\\($state( $progress_current of $progress_total)\\)]($style) ";
          cherry_pick = "[🍒 PICKING](${c.base08})";
          style = "${c.base08}";
        };
        c = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0B}";
          format = "[](${c.base0B})[$symbol($version)]($style)[](${c.base0B})";
        };
        cpp = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0B}";
          format = "[](${c.base0B})[$symbol($version)]($style)[](${c.base0B})";
        };
        python = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0B}";
          format = "[](${c.base0B})[$symbol($version)( \\($virtualenv\\))]($style)[](${c.base0B})";
        };
        lua = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0D}";
          format = "[](${c.base0D})[$symbol($version)]($style)[](${c.base0D})";
          detect_extensions = [ "lua" ];
          detect_files = [
            ".luarc.json"
            ".luarc.jsonc"
          ];
        };
        conda = {
          style = "fg:${c.base00} bg:${c.base0B}";
          format = "[](${c.base0B})[ $environment]($style)[](${c.base0B})";
          ignore_base = false;
        };
        nodejs = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0B}";
          format = "[](${c.base0B})[$symbol($version)]($style)[](${c.base0B})";
        };
        rust = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0A}";
          format = "[](${c.base0A})[$symbol($version)]($style)[](${c.base0A})";
        };
        golang = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0C}";
          format = "[](${c.base0C})[$symbol($version)]($style)[](${c.base0C})";
        };
        package = {
          symbol = "󰏗 ";
          style = "fg:${c.base00} bg:${c.base0A}";
          format = "[](${c.base0A})[$symbol$version]($style)[](${c.base0A})";
        };
        docker_context = {
          symbol = " ";
          style = "fg:${c.base00} bg:${c.base0D}";
          format = "[](${c.base0D})[$symbol$context]($style)[](${c.base0D})";
          only_with_files = false;
          detect_extensions = [ ];
          detect_files = [ ];
          detect_folders = [ ];
        };
        fill.symbol = " ";
        battery.disabled = true;
        time.disabled = true;
        aws.disabled = true;
        gcloud.disabled = true;
        kubernetes.disabled = true; # Kubernetes desactivado para evitar lecturas de disco innecesarias
        hostname = {
          ssh_only = true;
          style = "fg:${c.base00} bg:${c.base08}";
          format = "[](${c.base08})[󰣀 $hostname]($style)[](${c.base08})";
        };
        username.disabled = true;
      };
    };
  };
}
