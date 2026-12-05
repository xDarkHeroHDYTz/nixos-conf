{
  config,
  pkgs,
  ...
}:

let
  artcraftTokenPath = config.sops.secrets."control_token".path;
  openrouterKeyPath = config.sops.secrets."openrouter_api_key".path;
  geminiKeyPath = config.sops.secrets."gemini_api_key".path;
  searxSecretKeyPath = config.sops.secrets."searx_secret_key".path;
  obsidianApiKeyPath = config.sops.secrets."obsidian_api_key".path;

  filmcraftControlLauncher = pkgs.writeShellScript "filmcraft-control-launcher" ''
    export FILMCRAFT_CONTROL_TOKEN=$(${pkgs.coreutils}/bin/tr -d ' \n' < "${artcraftTokenPath}")
    exec filmcraft --control 7879 "$@"
  '';
in
{
  home.packages = with pkgs; [ rtk ]; # Dependencia de "opencode-rtk-plugin"

  programs.opencode = {
    enable = true;
    settings = {
      compaction = {
        auto = true;
        prune = true;
        reserved = 4096;
      };

      plugin = [
        "opencode-rtk-plugin"
        "@tarquinen/opencode-dcp"
        "opencode-supermemory"
        "@upstash/context7-opencode"
        "@dietrichgebert/ponytail"
      ];

      tools = {
        bash = true;
        read = true;
        edit = true;
        write = true;
        grep = true;
        glob = true;
        list = true;
        webfetch = true;
      };

      provider = {
        ollama = {
          npm = "@ai-sdk/openai-compatible";
          name = "Ollama";
          options = {
            baseURL = "http://127.0.0.1:11434/v1";
          };
          models = {
            "ornith-1.5:9b" = {
              name = "Ornith 1.5 9B";
              limit = {
                context = 65536;
                output = 4096;
              };
            };
            "qwen3.5:9b" = {
              name = "Qwen3.5 9B";
              limit = {
                context = 65536;
                output = 4096;
              };
            };
            "mimo-v2.6:9b" = {
              name = "MiMo v2.6 9B";
              limit = {
                context = 65536;
                output = 4096;
              };
            };
            "gemma4:12b" = {
              name = "Gemma 4 12B";
              limit = {
                context = 65536;
                output = 4096;
              };
            };
          };
        };

        openrouter = {
          npm = "@ai-sdk/openai-compatible";
          name = "OpenRouter";
          options = {
            baseURL = "https://openrouter.ai/api/v1";
            apiKey = "{file:${openrouterKeyPath}}";
            headers = {
              "HTTP-Referer" = "https://opencode.ai";
              "X-Title" = "OpenCode";
            };
          };
        };

        google = {
          npm = "@ai-sdk/google";
          name = "Google";
          options = {
            apiKey = "{file:${geminiKeyPath}}";
          };
        };
      };

      mcp = {
        searxng = {
          type = "local";
          enabled = true;
          # npx usa "#!/usr/bin/env node"; sin node en PATH falla al arrancar.
          command = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''export PATH="${pkgs.nodejs}/bin:$PATH"; exec npx -y mcp-searxng''
          ];
          environment = {
            SEARXNG_URL = "http://127.0.0.1:8888";
            SEARXNG_API_KEY = "{file:${searxSecretKeyPath}}";
          };
        };

        # MCPs por defecto "enabled = false" para ahorrar tokens y activarlos en demanda.
        photocraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "photocraft-cli"
            "mcp"
            "--bridge"
            "127.0.0.1:7878"
            "--control-token-file"
            artcraftTokenPath
          ];
        };

        filmcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''export FILMCRAFT_CONTROL_TOKEN=$(${pkgs.coreutils}/bin/tr -d ' \n' < "${artcraftTokenPath}"); exec filmcraft-cli --bridge 127.0.0.1:7879 mcp''
          ];
        };

        cadcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "cadcraft-cli"
            "mcp"
            "--connect"
            "127.0.0.1:7880"
            "--lazy"
          ];
        };

        vectorcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "vectorcraft-cli"
            "mcp"
            "--connect"
            "127.0.0.1:7979"
          ];
        };

        effectcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "effectcraft-cli"
            "mcp"
            "--bridge"
            "7881"
          ];
        };

        lightcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "lightcraft-cli"
            "mcp"
            "--connect"
            "127.0.0.1:7882"
          ];
        };

        soundcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "soundcraft-cli"
            "mcp"
            "--connect"
            "127.0.0.1:7883"
          ];
        };

        designcraft-bridge = {
          type = "local";
          enabled = false;
          command = [
            "designcraft-cli"
            "mcp"
            "--connect"
            "7884"
          ];
        };

        # Obsidian MCP plugin HTTP bridge (port 27124) via mcp-remote
        obsidian-bridge = {
          type = "local";
          enabled = false;
          command = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''export PATH="${pkgs.nodejs}/bin:$PATH" NODE_TLS_REJECT_UNAUTHORIZED=0; exec npx -y mcp-remote https://127.0.0.1:27124/mcp/ --header "Authorization: Bearer $(cat ${obsidianApiKeyPath})"''
          ];
        };
      };
    };
  };

  xdg.desktopEntries = {
    "ai.storyteller.photocraft" = {
      name = "PhotoCraft";
      genericName = "Editor de imágenes";
      exec = "photocraft --control 7878 --control-token-file ${artcraftTokenPath} %U";
      icon = "ai.storyteller.photocraft";
      terminal = false;
      categories = [
        "Graphics"
        "Photography"
      ];
    };

    "ai.storyteller.filmcraft" = {
      name = "FilmCraft";
      genericName = "Editor de video";
      exec = "${filmcraftControlLauncher} %U";
      icon = "ai.storyteller.filmcraft";
      terminal = false;
      categories = [
        "AudioVideo"
        "Video"
      ];
    };

    "ai.storyteller.cadcraft" = {
      name = "CADCraft";
      genericName = "Diseño CAD";
      exec = "cadcraft --control 7880 %U";
      icon = "ai.storyteller.cadcraft";
      terminal = false;
      categories = [
        "Graphics"
        "Engineering"
      ];
    };

    "ai.storyteller.vectorcraft" = {
      name = "VectorCraft";
      genericName = "Gráficos vectoriales";
      exec = "${pkgs.coreutils}/bin/env VECTORCRAFT_CONTROL_PORT=7979 vectorcraft --control 7979 %U";
      icon = "ai.storyteller.vectorcraft";
      terminal = false;
      categories = [
        "Graphics"
        "VectorGraphics"
      ];
    };

    "ai.storyteller.effectcraft" = {
      name = "EffectCraft";
      genericName = "Efectos visuales";
      exec = "effectcraft --control 7881 %U";
      icon = "ai.storyteller.effectcraft";
      terminal = false;
      categories = [
        "Graphics"
        "Video"
      ];
    };

    "ai.storyteller.lightcraft" = {
      name = "LightCraft";
      genericName = "Iluminación y render";
      exec = "lightcraft --control 7882 %U";
      icon = "ai.storyteller.lightcraft";
      terminal = false;
      categories = [
        "Graphics"
        "3DGraphics"
      ];
    };

    "ai.storyteller.soundcraft" = {
      name = "SoundCraft";
      genericName = "Edición de audio";
      exec = "soundcraft --control 7883 %U";
      icon = "ai.storyteller.soundcraft";
      terminal = false;
      categories = [
        "AudioVideo"
        "Audio"
      ];
    };

    "ai.storyteller.designcraft" = {
      name = "DesignCraft";
      genericName = "Diseño gráfico";
      exec = "designcraft --control 7884 %U";
      icon = "ai.storyteller.designcraft";
      terminal = false;
      categories = [
        "Graphics"
        "2DGraphics"
      ];
    };
  };

  # Prompt del sistema.
  home.file.".config/opencode/AGENTS.md".text = ''
    # Environment
    Declarative NixOS (Flakes, Home Manager at `~/.nixos-conf`), Wayland, Fish.

    # Capabilities & Tools
    - **Nix:** `nix run nixpkgs#<pkg> -- <args>`, `nix shell nixpkgs#<pkg> -c <cmd>`, `nix-shell -p <pkg>`, `nix develop`. Search: `nix search nixpkgs <query>`. Validate: `nix flake check`, `nix build`, `nix eval`, `nix fmt`. Permanent installs via `.nix` only; never `nix-env`.
    - **System:** `systemctl`, `journalctl`, `ss`, `ps`, `ip`, `lsblk`, `lspci`, `lsusb`, `free`, `df`, `nvidia-smi`, `ollama ps`. Clipboard: `wl-paste`/`wl-copy`. Use `bash -c` for non-Fish syntax.
    - **MCP & Search:** Prefer MCP over GUI. Use local **SearXNG** (`mcp.searxng` at `http://127.0.0.1:8888`) for web search, up-to-date docs, and NixOS options/packages verification. If an MCP bridge fails, check `*-ctrl` functions, verify the local service (`systemctl status searxng`), or inform the user.

    # Safety & Criteria
    - `/nix/store` and Nix-generated `/etc` files are immutable: edit `.nix` only. Never read, print, or expose secrets (`/run/secrets/`, `SEARXNG_API_KEY`).
    - Read-only diagnostics and ephemeral commands are free; confirm before `nixos-rebuild switch`, `home-manager switch`, or destructive actions.
    - Inspect before assuming, search via SearXNG when docs or package versions are uncertain, keep solutions declarative and reproducible, and validate before finishing.
  '';
}
