{
  config,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  programs.nixcord = {
    enable = true;

    discord.phoenix = {
      enable = true;
      clientMod = "sunbird";

      # Nixcord instala los temas en ${sunbird.configDir}/themes al activar.
      # Reutiliza el CSS de Stylix del target nixcord (ya se genera para Vencord).
      sunbird.themes.stylix = pkgs.writeText "stylix.theme.css" (
        config.stylix.targets.nixcord.themeBody + config.stylix.targets.nixcord.extraCss
      );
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

      # --- TEMAS NATIVOS (Stylix) ---
      "desktop-themes".enable = true;
      "desktop-themes".theme = "file:stylix.theme.css";
    };
  };

  # Manejador de esquema discord:// (usa Phoenix como principal)
  xdg.mimeApps.defaultApplications."x-scheme-handler/discord" = [ "discord-phoenix.desktop" ];
}
