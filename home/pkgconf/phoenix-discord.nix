{
  config,
  lib,
  inputs,
  ...
}:

let
  configHome = config.xdg.configHome;
  dataHome = config.xdg.dataHome;
  srcPath = "${configHome}/vesktop/themes/stylix.css";
  dstDir = "${dataHome}/discord-phoenix/sunbird/themes";
  dstPath = "${dstDir}/stylix.theme.css";
in
{
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  programs.nixcord = {
    enable = true;

    # Vesktop (via nixcord) para que Stylix genere el tema en vesktop/themes/stylix.css
    vesktop.enable = true;
    vesktop.settings = {
      hardwareVideoAcceleration = true;
      enableSplashScreen = false;
      splashTheming = false;
      arRPC = true;
      audio.workaround = true;
    };

    discord.phoenix = {
      enable = true;
      clientMod = "sunbird";
    };

    # Configuración de plugins Sunbird (solo los que tienen equivalente en Vencord/vesktop.nix)
    config.plugins.sunbird = {
      # --- PLUGINS CON EQUIVALENTE EN VENCORD (vesktop.nix) ---
      translate.enable = true;
      "message-logger".enable = true;
      "show-me-your-name".enable = true;
      "more-quick-reactions".enable = true;
      "fix-embeds".enable = true;
      fakenitro.enable = true;
      "blur-nsfw".enable = true;
      "better-folders".enable = true;
      "clear-urls".enable = true;
      "gif-provider-switcher".enable = true;
      "no-telemetry".enable = true;

      # --- TEMAS NATIVOS (para Stylix via target vesktop) ---
      "desktop-themes".enable = true;
      "desktop-themes".theme = "file:stylix.theme.css";
    };
  };

  # Script de activación: copia el tema de Stylix (generado en vesktop/themes/) al directorio de Sunbird
  home.activation.copyStylixThemeToPhoenix = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    set -euo pipefail
    src="${srcPath}"
    dstDir="${dstDir}"
    dst="${dstPath}"

    if [[ -f "$src" ]]; then
      mkdir -p "$dstDir"
      cp -f "$src" "$dst"
      echo "Stylix theme copied to Phoenix/Sunbird: $dst"
    else
      echo "Stylix theme not found at $src (stylix.targets.vesktop.enable = true?)"
    fi
  '';

  # Manejador de esquema discord:// (usa Phoenix como principal)
  xdg.mimeApps.defaultApplications."x-scheme-handler/discord" = [ "discord-phoenix.desktop" ];
}
