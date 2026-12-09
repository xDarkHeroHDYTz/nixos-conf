{
  config,
  pkgs,
  inputs,
  ...
}:

let
  terminal = config.home.sessionVariables.TERMINAL;
in
{
  imports = [  inputs.nixvim.homeModules.nixvim ];

  programs.nixvim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;

    # Opciones nativas de Neovim en Nixvim
    opts = {
      number = true;
      relativenumber = true;
      scrolloff = 8;
      expandtab = true;
      shiftwidth = 2;
      tabstop = 2;
      smartindent = true;
      termguicolors = true;
      undofile = true;
    };

    # Herramientas externas que invocan plugins o comandos (sin Mason)
    extraPackages = with pkgs; [
      ripgrep
      fd
      lazygit
      bat
    ];

    plugins = {
      # UI
      alpha.enable = true;
      bufferline.enable = true;
      lualine.enable = true;
      noice.enable = true;
      notify.enable = true;

      # Edición y navegación
      comment.enable = true;
      flash.enable = true;
      gitsigns.enable = true;
      indent-blankline.enable = true;
      mini = {
        enable = true;
        modules = {
          ai = { };
          surround = { };
        };
      };
      trouble.enable = true;
      which-key.enable = true;

      # Autocompletado, formateo y LSP
      blink-cmp.enable = true;
      conform-nvim.enable = true;
      lazydev.enable = true;
      lsp = {
        enable = true;
        servers = {
          nixd.enable = true;
          clangd.enable = true;
        };
      };

      # Fuzzy finding y Treesitter
      telescope = {
        enable = true;
        extensions.fzf-native.enable = true;
      };
      treesitter = {
        enable = true;
        nixvimInjections = true;
      };
      treesitter-textobjects.enable = true;

      # Utilidades y sesiones (evitamos activar auto-session y persistence a la vez)
      oil.enable = true;
      persistence.enable = true;
      todo-comments.enable = true;
      sleuth.enable = true;
    };

    extraConfigLua = ''
      -- Ajustes adicionales de Lua si los necesitas
    '';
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
          "text/x-c++src"
          "text/x-csrc"
          "application/x-shellscript"
          "application/x-yaml"
          "application/json"
          "application/xml"
          "text/css"
        ];
      };

      bat-viewer = {
        name = "BAT Viewer (Terminal)";
        genericName = "Visor de Texto";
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

    mimeApps = {
      enable = true;
      defaultApplications = {
        # --- Texto, Código y Configuración (Neovim / Terminal) ---
        "text/plain" = [ "nvim-terminal.desktop" ];
        "text/x-c++src" = [ "nvim-terminal.desktop" ];
        "text/x-csrc" = [ "nvim-terminal.desktop" ];
        "application/x-shellscript" = [ "nvim-terminal.desktop" ];
        "application/x-yaml" = [ "nvim-terminal.desktop" ];
        "application/json" = [ "nvim-terminal.desktop" ];
        "application/xml" = [ "nvim-terminal.desktop" ];
        "text/css" = [ "nvim-terminal.desktop" ];

        # --- Visualización de Logs (bat) ---
        "text/x-log" = [ "bat-viewer.desktop" ];
      };
    };
  };
}
