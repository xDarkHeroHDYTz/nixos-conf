{
  config,
  pkgs,
  ...
}:

let
  terminal = config.home.sessionVariables.TERMINAL;
in
{
  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    plugins = with pkgs.vimPlugins; [
      base16-nvim # Tema Stylix
      LazyVim
    ];
  };

  xdg = {
    desktopEntries = {
      nvim = {
        name = "Neovim";
        exec = "nvim";
        noDisplay = true;
      };
      nvim-terminal = {
        name = "Neovim (Terminal)";
        genericName = "Editor de Texto";
        exec = "${terminal} -e nvim %F";
        icon = "nvim";
        terminal = false;
        categories = [
          "Utility"
          "TextEditor"
        ];
        mimeType = [
          "text/plain"
          "application/x-shellscript"
        ];
      };
      bat-viewer = {
        name = "BAT Viewer (Terminal)";
        exec = "${terminal} -e bat --paging=always %F";
        icon = "text-editor";
        terminal = false;
        categories = [
          "Utility"
          "TextEditor"
        ];
        mimeType = [ "text/x-log" ];
      };
    };

    mimeApps.defaultApplications = {
      # --- Texto, Código y Configuración (Neovim / Terminal) ---
      "text/plain" = [ "nvim-terminal.desktop" ];
      "application/x-shellscript" = [ "nvim-terminal.desktop" ];
      "application/x-yaml" = [ "nvim-terminal.desktop" ];
      "application/json" = [ "nvim-terminal.desktop" ];
      "application/xml" = [ "nvim-terminal.desktop" ];
      "text/css" = [ "nvim-terminal.desktop" ];
      # --- Visualización de Texto por Terminal (bat) ---
      "text/x-log" = [ "bat-viewer.desktop" ];
    };
  };
}
