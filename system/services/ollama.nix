{ config, inputs, ... }:

{
  # --- SERVICIO OLLAMA ---
  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = 11434;
    loadModels = [
      "ornith-1.5:9b"
      "qwen3.5:9b"
      "mimo-v2.6:9b"
      "gemma4:12b"
    ];
    environmentVariables = {
      # Contexto por defecto (el mismo definido en home/pkgconf/opencode.nix).
      OLLAMA_CONTEXT_LENGTH = "65536";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      # Por defecto se quedan 3 modelos residentes (3 × GPUs). Aquí hay 4
      # modelos de 9-12B: limitar a 1 evita swap de VRAM/RAM y mantiene
      # la latencia predecible. Subirlo si se alterna mucho entre modelos.
      OLLAMA_MAX_LOADED_MODELS = "1";
      # Una petición a la vez (uso personal de OpenCode): el KV cache no se
      # multiplica por el número de slots paralelos.
      OLLAMA_NUM_PARALLEL = "1";
    };
  };

  # --- SERVICIO SEARXNG ---
  # sops-nix a nivel sistema: el secreto vive en home/secrets/secrets.yaml,
  # pero el servicio searx corre como usuario del sistema.
  imports = [ inputs.sops-nix.nixosModules.sops ];

  sops = {
    defaultSopsFile = ../../home/secrets/secrets.yaml;
    age.keyFile = "${config.users.users.lisandro.home}/.config/sops/age/keys.txt";
    secrets."searx_secret_key" = {
      owner = "searx";
      mode = "0400";
    };
    templates."searx.env" = {
      content = "SEARX_SECRET_KEY=${config.sops.placeholder."searx_secret_key"}\n";
      owner = "searx";
      mode = "0400";
    };
  };
  services.searx = {
    enable = true;
    environmentFile = config.sops.templates."searx.env".path;
    settings = {
      server = {
        bind_address = "127.0.0.1";
        port = 8888;
        # envsubst lo sustituye desde searx.env al iniciar searx-init.
        secret_key = "$SEARX_SECRET_KEY";
      };
      search = {
        formats = [
          "html"
          "json"
        ];
      };
    };
  };
}
