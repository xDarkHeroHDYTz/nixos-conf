{
  lib,
  ...
}:

{
  # --- SERVICIO OLLAMA ---
  # `loadModels` se define por host:
  #   hosts/pc/models.nix
  #   hosts/laptop/models.nix
  # El unit ya ordena tras network-online.target, pero NetworkManager declara
  # la red online antes de que resuelva DNS. Sin límite de reintentos, espera
  # y vuelve a intentar en vez de quedarse sin modelos.
  systemd.services.ollama-model-loader.startLimitIntervalSec = 0;

  services.ollama = {
    enable = true;
    host = "127.0.0.1";
    port = 11434;
    loadModels = [
      "lfm3-omni:2b" # Modelo general para audio y vision
    ];
    environmentVariables = {
      # Directorio de los blobs de modelo. Fijo para que PC y Laptop usen el
      # MISMO camino y los modelos se puedan compartir/copiar entre máquinas.
      OLLAMA_MODELS = "/var/lib/ollama/models";
      # Contexto por defecto (el mismo definido en home/pkgconf/opencode.nix).
      OLLAMA_CONTEXT_LENGTH = "65536";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      # Cada host carga 4 modelos (1,7-12B) además del general. Por defecto se
      # quedan 3 residentes (3 × GPUs): limitar a 1 evita swap de VRAM/RAM y
      # mantiene la latencia predecible. Subirlo si se alterna mucho.
      OLLAMA_MAX_LOADED_MODELS = "1";
      # Una petición a la vez (uso personal de OpenCode): el KV cache no se
      # multiplica por el número de slots paralelos.
      OLLAMA_NUM_PARALLEL = "1";
      # PC lo sube a 30m (hosts/pc/configuration.nix); laptop mantiene 5m.
      OLLAMA_KEEP_ALIVE = lib.mkDefault "5m";
    };
  };
}
