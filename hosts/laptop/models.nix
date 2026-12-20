_:

{
  services.ollama.loadModels = [
    "qwen3.5:4b"
    "bonsai-2:9b"
    "gemma4:e2b-it-qat"
    "lfm3:1.7b"
  ];

  # No hacer `ollama pull` al arrancar con batería (despierta CPU/red/dGPU).
  # Si se arranca sin cargador, el loader se omite hasta el próximo arranque
  # con AC o un `systemctl start ollama-model-loader` manual.
  systemd.services.ollama-model-loader.unitConfig.ConditionACPower = true;
}
