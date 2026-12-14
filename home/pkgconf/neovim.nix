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
  imports = [ inputs.nixvim.homeModules.nixvim ];

  programs.nixvim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;

    # Tecla líder: espacio
    globals = {
      mapleader = " ";
      maplocalleader = " ";
    };

    # Atajos de teclado
    keymaps = [
      # --- GENERAL ---
      {
        mode = "n";
        key = "<Esc>";
        action = "<cmd>nohlsearch<CR>";
        options.desc = "Limpiar resaltado de búsqueda";
      }
      {
        mode = "n";
        key = "<leader>w";
        action = "<cmd>w<CR>";
        options.desc = "Guardar archivo";
      }
      {
        mode = "n";
        key = "<leader>q";
        action = "<cmd>q<CR>";
        options.desc = "Cerrar ventana";
      }
      {
        mode = "n";
        key = "<leader>?";
        action = "<cmd>WhichKey<CR>";
        options.desc = "Ver atajos (which-key)";
      }

      # --- BUFFERS (bufferline.nvim) ---
      {
        mode = "n";
        key = "<S-l>";
        action = "<cmd>BufferLineCycleNext<CR>";
        options.desc = "Siguiente buffer";
      }
      {
        mode = "n";
        key = "<S-h>";
        action = "<cmd>BufferLineCyclePrev<CR>";
        options.desc = "Buffer anterior";
      }
      {
        mode = "n";
        key = "<leader>bd";
        action = "<cmd>bd<CR>";
        options.desc = "Cerrar buffer actual";
      }
      {
        mode = "n";
        key = "<leader>bp";
        action = "<cmd>BufferLinePick<CR>";
        options.desc = "Elegir buffer con letra";
      }
      {
        mode = "n";
        key = "<leader>bo";
        action = "<cmd>BufferLineCloseOthers<CR>";
        options.desc = "Cerrar otros buffers";
      }
      {
        mode = "n";
        key = "<leader>bl";
        action = "<cmd>BufferLineCloseLeft<CR>";
        options.desc = "Cerrar buffers a la izquierda";
      }
      {
        mode = "n";
        key = "<leader>br";
        action = "<cmd>BufferLineCloseRight<CR>";
        options.desc = "Cerrar buffers a la derecha";
      }
      {
        mode = "n";
        key = "[b";
        action = "<cmd>BufferLineCyclePrev<CR>";
        options.desc = "Buffer anterior";
      }
      {
        mode = "n";
        key = "]b";
        action = "<cmd>BufferLineCycleNext<CR>";
        options.desc = "Buffer siguiente";
      }

      # --- PESTAÑAS (buffers mostrados por bufferline) ---
      {
        mode = "n";
        key = "<leader>tn";
        action = "<cmd>enew<CR>";
        options.desc = "Nueva pestaña";
      }
      {
        mode = "n";
        key = "<leader>tc";
        action = "<cmd>bd<CR>";
        options.desc = "Cerrar pestaña";
      }
      {
        mode = "n";
        key = "<leader>tl";
        action = "<cmd>BufferLineCycleNext<CR>";
        options.desc = "Pestaña siguiente";
      }
      {
        mode = "n";
        key = "<leader>th";
        action = "<cmd>BufferLineCyclePrev<CR>";
        options.desc = "Pestaña anterior";
      }
      {
        mode = "n";
        key = "<leader>to";
        action = "<cmd>BufferLineCloseOthers<CR>";
        options.desc = "Cerrar las demás pestañas";
      }

      # --- PANELES DIVIDIDOS (splits) ---
      {
        mode = "n";
        key = "<leader>sv";
        action = "<cmd>vsplit<CR>";
        options.desc = "Dividir vertical";
      }
      {
        mode = "n";
        key = "<leader>sh";
        action = "<cmd>split<CR>";
        options.desc = "Dividir horizontal";
      }
      {
        mode = "n";
        key = "<leader>-";
        action = "<cmd>split<CR>";
        options.desc = "Dividir debajo";
      }
      {
        mode = "n";
        key = "<leader>|";
        action = "<cmd>vsplit<CR>";
        options.desc = "Dividir a la derecha";
      }
      {
        mode = "n";
        key = "<C-h>";
        action = "<C-w>h";
        options.desc = "Ir al panel izquierdo";
      }
      {
        mode = "n";
        key = "<C-j>";
        action = "<C-w>j";
        options.desc = "Ir al panel inferior";
      }
      {
        mode = "n";
        key = "<C-k>";
        action = "<C-w>k";
        options.desc = "Ir al panel superior";
      }
      {
        mode = "n";
        key = "<C-l>";
        action = "<C-w>l";
        options.desc = "Ir al panel derecho";
      }
      {
        mode = "n";
        key = "<C-Up>";
        action = "<cmd>resize +2<CR>";
        options.desc = "Aumentar alto de la ventana";
      }
      {
        mode = "n";
        key = "<C-Down>";
        action = "<cmd>resize -2<CR>";
        options.desc = "Reducir alto de la ventana";
      }
      {
        mode = "n";
        key = "<C-Left>";
        action = "<cmd>vertical resize -2<CR>";
        options.desc = "Reducir ancho de la ventana";
      }
      {
        mode = "n";
        key = "<C-Right>";
        action = "<cmd>vertical resize +2<CR>";
        options.desc = "Aumentar ancho de la ventana";
      }

      # --- ARCHIVOS Y BÚSQUEDA (Oil y Telescope) ---
      {
        mode = "n";
        key = "-";
        action = "<cmd>Oil<CR>";
        options.desc = "Abrir explorador Oil";
      }
      {
        mode = "n";
        key = "<leader>ff";
        action = "<cmd>Telescope find_files<CR>";
        options.desc = "Buscar archivos";
      }
      {
        mode = "n";
        key = "<leader>fg";
        action = "<cmd>Telescope live_grep<CR>";
        options.desc = "Buscar texto (ripgrep)";
      }
      {
        mode = "n";
        key = "<leader>fb";
        action = "<cmd>Telescope buffers<CR>";
        options.desc = "Listar buffers";
      }
      {
        mode = "n";
        key = "<leader>fr";
        action = "<cmd>Telescope oldfiles<CR>";
        options.desc = "Archivos recientes";
      }
      {
        mode = "n";
        key = "<leader><space>";
        action = "<cmd>Telescope find_files<CR>";
        options.desc = "Buscar archivos (raíz)";
      }
      {
        mode = "n";
        key = "<leader>/";
        action = "<cmd>Telescope live_grep<CR>";
        options.desc = "Buscar texto (ripgrep)";
      }
      {
        mode = "n";
        key = "<leader>,";
        action = "<cmd>Telescope buffers<CR>";
        options.desc = "Listar buffers";
      }
      {
        mode = "n";
        key = "<leader>:";
        action = "<cmd>Telescope command_history<CR>";
        options.desc = "Historial de comandos";
      }
      {
        mode = "n";
        key = "<leader>sw";
        action = "<cmd>Telescope grep_string<CR>";
        options.desc = "Buscar palabra bajo el cursor";
      }
      {
        mode = "n";
        key = "<leader>sk";
        action = "<cmd>Telescope keymaps<CR>";
        options.desc = "Buscar atajos de teclado";
      }
      {
        mode = "n";
        key = "<leader>sd";
        action = "<cmd>Telescope diagnostics<CR>";
        options.desc = "Buscar diagnósticos";
      }
      {
        mode = "n";
        key = "<leader>sr";
        action = "<cmd>Telescope resume<CR>";
        options.desc = "Reanudar última búsqueda";
      }

      # --- SALTOS RÁPIDOS (flash.nvim) ---
      {
        mode = [
          "n"
          "x"
          "o"
        ];
        key = "s";
        action.__raw = "function() require('flash').jump() end";
        options.desc = "Salto rápido (flash)";
      }
      {
        mode = [
          "n"
          "x"
          "o"
        ];
        key = "S";
        action.__raw = "function() require('flash').treesitter() end";
        options.desc = "Salto por nodo Treesitter (flash)";
      }

      # --- LSP Y CÓDIGO (nixd, clangd, Trouble y Conform) ---
      {
        mode = "n";
        key = "gd";
        action = "<cmd>lua vim.lsp.buf.definition()<CR>";
        options.desc = "Ir a definición";
      }
      {
        mode = "n";
        key = "gr";
        action = "<cmd>Telescope lsp_references<CR>";
        options.desc = "Ver referencias";
      }
      {
        mode = "n";
        key = "gI";
        action = "<cmd>lua vim.lsp.buf.implementation()<CR>";
        options.desc = "Ir a implementación";
      }
      {
        mode = "n";
        key = "gD";
        action = "<cmd>lua vim.lsp.buf.declaration()<CR>";
        options.desc = "Ir a declaración";
      }
      {
        mode = "n";
        key = "gy";
        action = "<cmd>lua vim.lsp.buf.type_definition()<CR>";
        options.desc = "Ir a definición de tipo";
      }
      {
        mode = "n";
        key = "gK";
        action = "<cmd>lua vim.lsp.buf.signature_help()<CR>";
        options.desc = "Ayuda de firma";
      }
      {
        mode = "n";
        key = "K";
        action = "<cmd>lua vim.lsp.buf.hover()<CR>";
        options.desc = "Documentación rápida";
      }
      {
        mode = "n";
        key = "<leader>ca";
        action = "<cmd>lua vim.lsp.buf.code_action()<CR>";
        options.desc = "Acciones de código";
      }
      {
        mode = "n";
        key = "<leader>rn";
        action = "<cmd>lua vim.lsp.buf.rename()<CR>";
        options.desc = "Renombrar símbolo";
      }
      {
        mode = "n";
        key = "<leader>cf";
        action = "<cmd>lua require('conform').format({ async = true })<CR>";
        options.desc = "Formatear archivo";
      }
      {
        mode = "n";
        key = "<leader>cd";
        action = "<cmd>lua vim.diagnostic.open_float()<CR>";
        options.desc = "Diagnóstico de la línea";
      }
      {
        mode = "n";
        key = "<leader>cl";
        action = "<cmd>checkhealth vim.lsp<CR>";
        options.desc = "Salud del LSP";
      }
      {
        mode = "n";
        key = "<leader>co";
        action.__raw = ''
          function()
            vim.lsp.buf.code_action({
              context = { only = { "source.organizeImports" }, apply = true },
            })
          end
        '';
        options.desc = "Organizar imports";
      }
      {
        mode = "n";
        key = "<leader>uh";
        action.__raw = "function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end";
        options.desc = "Alternar inlay hints";
      }
      {
        mode = "n";
        key = "<leader>ss";
        action = "<cmd>Telescope lsp_document_symbols<CR>";
        options.desc = "Símbolos del documento";
      }
      {
        mode = "n";
        key = "<leader>sS";
        action = "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>";
        options.desc = "Símbolos del workspace";
      }
      {
        mode = "n";
        key = "<leader>xx";
        action = "<cmd>Trouble diagnostics toggle<CR>";
        options.desc = "Panel de errores (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>xX";
        action = "<cmd>Trouble diagnostics toggle filter.buf=0<CR>";
        options.desc = "Diagnósticos del buffer (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>xL";
        action = "<cmd>Trouble loclist toggle<CR>";
        options.desc = "Lista de ubicaciones (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>xQ";
        action = "<cmd>Trouble qflist toggle<CR>";
        options.desc = "Lista rápida (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>cs";
        action = "<cmd>Trouble symbols toggle focus=false<CR>";
        options.desc = "Símbolos (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>cS";
        action = "<cmd>Trouble lsp toggle focus=false win.position=right<CR>";
        options.desc = "Referencias y definiciones (Trouble)";
      }
      {
        mode = "n";
        key = "<leader>ft";
        action = "<cmd>TodoTelescope<CR>";
        options.desc = "Buscar comentarios TODO";
      }

      # --- GIT (gitsigns.nvim y lazygit.nvim) ---
      {
        mode = "n";
        key = "<leader>gg";
        action = "<cmd>LazyGit<CR>";
        options.desc = "Abrir LazyGit";
      }
      {
        mode = "n";
        key = "<leader>gf";
        action = "<cmd>LazyGitCurrentFile<CR>";
        options.desc = "Historial del archivo en LazyGit";
      }
      {
        mode = "n";
        key = "<leader>hs";
        action = "<cmd>Gitsigns stage_hunk<CR>";
        options.desc = "Stage del hunk";
      }
      {
        mode = "n";
        key = "<leader>hr";
        action = "<cmd>Gitsigns reset_hunk<CR>";
        options.desc = "Descartar hunk";
      }
      {
        mode = "n";
        key = "<leader>hS";
        action = "<cmd>Gitsigns stage_buffer<CR>";
        options.desc = "Stage del buffer";
      }
      {
        mode = "n";
        key = "<leader>hR";
        action = "<cmd>Gitsigns reset_buffer<CR>";
        options.desc = "Descartar buffer";
      }
      {
        mode = "n";
        key = "<leader>hp";
        action = "<cmd>Gitsigns preview_hunk<CR>";
        options.desc = "Previsualizar hunk";
      }
      {
        mode = "n";
        key = "<leader>hb";
        action = "<cmd>Gitsigns blame_line<CR>";
        options.desc = "Blame de la línea";
      }
      {
        mode = "n";
        key = "<leader>hd";
        action = "<cmd>Gitsigns diffthis<CR>";
        options.desc = "Diff del buffer";
      }
      {
        mode = "n";
        key = "<leader>hD";
        action = "<cmd>Gitsigns diffthis ~<CR>";
        options.desc = "Diff contra HEAD~";
      }
      {
        mode = "n";
        key = "<leader>ht";
        action = "<cmd>Gitsigns toggle_deleted<CR>";
        options.desc = "Alternar líneas borradas";
      }

      # --- SESIONES (persistence.nvim) ---
      {
        mode = "n";
        key = "<leader>qs";
        action.__raw = "function() require('persistence').load() end";
        options.desc = "Restaurar sesión";
      }
      {
        mode = "n";
        key = "<leader>ql";
        action.__raw = "function() require('persistence').load({ last = true }) end";
        options.desc = "Restaurar última sesión";
      }
      {
        mode = "n";
        key = "<leader>qd";
        action.__raw = "function() require('persistence').stop() end";
        options.desc = "No guardar la sesión actual";
      }
      {
        mode = "n";
        key = "<leader>qS";
        action.__raw = "function() require('persistence').select() end";
        options.desc = "Elegir sesión";
      }
    ];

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
      clipboard = "unnamedplus"; # Comparte copiar/pegar con Wayland
    };

    # Herramientas externas que invocan plugins o comandos (sin Mason)
    extraPackages = with pkgs; [
      ripgrep
      fd
      lazygit
      bat
      wl-clipboard # Proveedor del portapapeles para clipboard = "unnamedplus"
    ];

    plugins = {
      # UI
      alpha = {
        enable = true;
        theme = "dashboard";
      };
      bufferline = {
        enable = true;
        # Sin el "!" de bufferline por defecto: no descartar buffers modificados.
        settings.options.close_command = "bdelete %d";
      };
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
      lazygit.enable = true;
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
