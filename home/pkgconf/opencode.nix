{
  lib,
  config,
  osConfig,
  pkgs,
  ...
}:

let
  models = osConfig.services.ollama.loadModels or [ ];
  # Cambiar a true para habilitar el MCP de Obsidian.
  obsidianEnabled = false;
  obsidianHeadersPath = "${config.xdg.configHome}/opencode/obsidian-mcp-headers";
  obsidianCaCertPath = "${config.xdg.configHome}/opencode/obsidian-local-rest-api.crt";
  artcraftTokenPath = config.sops.secrets."control_token".path;
  openrouterKeyPath = config.sops.secrets."openrouter_api_key".path;
  geminiKeyPath = config.sops.secrets."gemini_api_key".path;

  filmcraftControlLauncher = pkgs.writeShellScript "filmcraft-control-launcher" ''
    export FILMCRAFT_CONTROL_TOKEN=$(${pkgs.coreutils}/bin/tr -d ' \n' < "${artcraftTokenPath}")
    exec filmcraft --control 7879 "$@"
  '';

  # geckodriver valida el binario con `--version` y espera "Mozilla Firefox".
  # LibreWolf responde "LibreWolf ..."; se reescribe solo esa consulta.
  firefoxMcpBinary = pkgs.writeShellScript "librewolf-firefox-mcp" ''
    if [ "''${1:-}" = "--version" ]; then
      ${lib.getExe pkgs.librewolf-bin} --version | ${pkgs.gnused}/bin/sed 's/^LibreWolf/Mozilla Firefox/'
      exit 0
    fi
    exec ${lib.getExe pkgs.librewolf-bin} "$@"
  '';
in
{
  home.packages = with pkgs; [ rtk ]; # Dependencia de "opencode-rtk-plugin"

  # Stylix genera tui.json (ignorado por OpenCode 2) y un tema en formato viejo;
  # el tema "system" toma los colores de la terminal ya estilizada.
  stylix.targets.opencode.enable = false;
  programs.opencode.cli.theme = {
    name = "system";
    mode = "system";
  };

  # El token de Obsidian va en un archivo de cabeceras, no en argv. Solo se
  # escribe cuando el MCP está habilitado.
  sops.templates."obsidian-mcp-headers" = lib.mkIf obsidianEnabled {
    path = obsidianHeadersPath;
    content = "Authorization: Bearer ${config.sops.placeholder.obsidian_api_key}\n";
  };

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
        "@upstash/context7-opencode"
        "@dietrichgebert/ponytail"
      ];

      # Login (OAuth en el navegador, una sola vez). `nix shell` asegura node en
      # PATH; con solo npx, el binario falla con `env: 'node'`:
      #   nix shell nixpkgs#nodejs -c npx -y opencode-supermemory@latest login
      # Guarda ~/.supermemory-opencode/credentials.json. Verificar con `status`.
      # Headless: SUPERMEMORY_API_KEY o apiKey en ~/.config/opencode/supermemory.jsonc.
      plugins = [ "opencode-supermemory" ];
      permission.supermemory_recall = "allow";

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
          # Un solo límite aplicado a todos los modelos. El mapa se genera
          # automáticamente desde `models` (genAttrs), así PC y Laptop cargan
          # sus propios modelos con los mismos contextos/salidas.
          models = lib.genAttrs models (name: {
            inherit name;
            limit = {
              context = 65536;
              output = 4096;
            };
          });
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
          # mcp-searxng empaquetado en nixpkgs: versión fija, sin npx ni red.
          command = [ "${pkgs.mcp-searxng}/bin/mcp-searxng" ];
          environment = {
            # mcp-searxng solo necesita SEARXNG_URL; no usa el secret_key de SearXNG.
            SEARXNG_URL = "http://127.0.0.1:8888";
          };
        };

        # LibreWolf real para sitios con sesión o JavaScript. Usa un perfil
        # aparte en ~/.firefox-mcp; no toca el perfil normal. Desactivado por
        # defecto porque consume tokens y abre una ventana.
        # shortcut: npx descarga @mozilla/firefox-mcp y sus dependencias en
        # runtime; empaquetar con buildNpmPackage cuando moleste.
        firefox = {
          type = "local";
          enabled = false;
          command = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''export PATH="${pkgs.nodejs}/bin:$PATH"; exec npx -y @mozilla/firefox-mcp@0.11.2 --firefoxPath "${firefoxMcpBinary}" --autoProfile --toolPreset slim''
          ];
        };

        # Obsidian Local REST API (plugin). El token va en un archivo de
        # cabeceras. Para usar TLS, exportar el certificado del plugin a
        # obsidianCaCertPath; no se desactiva la verificación.
        obsidian-bridge = {
          type = "local";
          enabled = obsidianEnabled;
          command = [
            "${pkgs.bash}/bin/bash"
            "-c"
            ''export PATH="${pkgs.nodejs}/bin:$PATH"; exec npx -y -p mcp-remote@0.17.4 -c "NODE_EXTRA_CA_CERTS=${obsidianCaCertPath} exec mcp-remote https://127.0.0.1:27124/mcp/ --header-file $OBSIDIAN_MCP_HEADERS"''
          ];
          environment = {
            OBSIDIAN_MCP_HEADERS = obsidianHeadersPath;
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

  home.file.".config/opencode/AGENTS.md".text = ''
    # Entorno
    NixOS declarativo (Flakes, Home Manager en `~/.nixos-conf`), Wayland, Fish.

    # Capacidades y herramientas
    - **Nix:** `nix run nixpkgs#<pkg> -- <args>`, `nix shell nixpkgs#<pkg> -c <cmd>`, `nix develop`. Buscar: `nix search nixpkgs <query>`. Validar: `nix flake check`, `nix build`, `nix eval`, `nix fmt`. Instalaciones permanentes solo vía `.nix`; nunca `nix-env`.
    - **Sistema:** `systemctl`, `journalctl`, `ss`, `ps`, `ip`, `lsblk`, `lspci`, `lsusb`, `free`, `df`, `nvidia-smi`, `ollama ps`. Portapapeles: `wl-paste`/`wl-copy`. Usar `bash -c` para sintaxis que no sea de Fish.
    - **MCP y búsqueda:** Preferir MCP sobre GUI. Usar **SearXNG** local (`mcp.searxng` en `http://127.0.0.1:8888`) para búsquedas web, documentación actualizada y verificación de opciones/paquetes de NixOS. Si falla un puente MCP, revisar las funciones `*-ctrl`, verificar el servicio local (`systemctl status searx`) o avisar al usuario.

    # Seguridad y criterios
    - `/nix/store` y los archivos `/etc` generados por Nix son inmutables: editar solo `.nix`. Nunca leer, imprimir ni exponer secretos (`/run/secrets/`).
    - Los diagnósticos de solo lectura y los comandos efímeros no requieren confirmación; confirmar antes de `nixos-rebuild switch`, `home-manager switch` o acciones destructivas.
    - Inspeccionar antes de asumir, buscar en SearXNG cuando la documentación o las versiones de paquetes sean inciertas, mantener soluciones declarativas y reproducibles, y validar antes de terminar.
  '';
}
