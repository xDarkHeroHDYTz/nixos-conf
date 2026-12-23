{
  config,
  ...
}:

let
  terminal = config.home.sessionVariables.TERMINAL;
  browser = config.home.sessionVariables.BROWSER;
  filemanager = config.home.sessionVariables.FILE_MANAGER;
in
{
  programs.umbriel.keybindGroups = [
    {
      name = "Sistema y ayuda";
      keybinds = {
        # --- SISTEMA Y AYUDA ---
        # El panel del plugin filtra por palabra; el cheatsheet nativo no busca.
        "Mod+Shift+Slash" = "spawn noctalia msg panel-toggle soul/umbriel-keybinds:panel";
        "Mod+Slash" = "spawn noctalia msg panel-toggle soul/umbriel-keybinds:panel";
        "Ctrl+Alt+Delete" = "session-quit skip-confirmation";

      };
    }
    {
      name = "Noctalia";
      keybinds = {
        # --- NOCTALIA INTERFACE ---
        "Mod+I" = "spawn noctalia msg settings-open";
        "Mod+Space" = "spawn noctalia msg panel-toggle launcher";
        "Mod+Ctrl+C" = "spawn noctalia msg panel-toggle control-center";
        "Mod+Escape" = "spawn noctalia msg panel-toggle session";
        "Mod+U" = "spawn noctalia msg panel-toggle avivbintangaringga/nix-monitor:panel";
        "Mod+W" = "spawn noctalia msg panel-toggle wallpaper";
        "Mod+Shift+W" = "spawn noctalia msg panel-toggle noctalia/wallhaven:browser";
        "Mod+V" = "spawn noctalia msg panel-toggle clipboard";
        "Mod+M" = "spawn noctalia msg panel-toggle marccvictoria/llamanager:panel";
        "Mod+Ctrl+D" = "spawn noctalia msg panel-toggle jonilchan/display-manager:panel";
        "Mod+Ctrl+O" = "spawn noctalia msg panel-toggle ayagmar/obs-control:controls";
        # Alterna grabación en OBS (lo inicia minimizado si está cerrado).
        "Mod+Alt+R" = "spawn noctalia msg plugin ayagmar/obs-control:controller all toggle-record";
        # Guarda el replay; requiere el buffer de replay activo.
        "Mod+Alt+Shift+R" = "spawn noctalia msg plugin ayagmar/obs-control:controller all save-replay";

      };
    }
    {
      name = "Notificaciones y energía";
      keybinds = {
        # --- NOTIFICACIONES, ENERGÍA Y UTILIDADES ---
        "Mod+Shift+V" = "spawn noctalia msg clipboard-clear";
        "Mod+Shift+N" = "spawn noctalia msg notification-clear-history";
        "Mod+N" = "spawn noctalia msg notification-dnd-toggle";
        "Mod+Ctrl+P" = "spawn noctalia msg power-cycle";
        "Mod+C" = "spawn noctalia msg caffeine-toggle";
        "Mod+Shift+I" = "shortcuts-inhibit-toggle";

      };
    }
    {
      name = "Scratchpads";
      keybinds = {
        # --- SCRATCHPADS (VENTANA TEMPORAL GLOBAL) ---
        "Mod+Shift+Space" = "scratchpad-toggle";
        "Mod+Ctrl+Space" = "window-move-to-scratchpad";
        "Mod+Alt+Space" = "scratchpad-window-cycle";

      };
    }
    {
      name = "Aplicaciones";
      keybinds = {
        # --- APLICACIONES ---
        "Mod+Return" = "spawn ${terminal}";
        "Mod+Shift+Return" = "spawn ${browser}";
        "Mod+B" = "spawn ${browser}";
        "Mod+Alt+B" = "spawn ${browser} -p private";
        "Mod+E" = "spawn ${filemanager}";
        "Mod+Ctrl+A" = "spawn ${terminal} -e wiremix";
        "Mod+Alt+M" = "spawn ${terminal} -e cliamp ${config.xdg.userDirs.music}";

      };
    }
    {
      name = "Ventanas";
      keybinds = {
        # --- GESTIÓN DE VENTANAS Y PANELES ---
        "Mod+Q" = "window-close";
        "Mod+Shift+Q" = "window-kill"; # cierre forzado: puede perder datos sin guardar
        "Mod+T" = "window-toggle-floating";
        "Mod+Shift+T" = "window-focus-switch-floating";
        "Mod+Z" = "column-toggle-tabbed";
        "Mod+O" = "overview-toggle";
        "Mod+Shift+O" = "overview-toggle spread";
        "Mod+Shift+P" = "window-toggle-pinned";
        "Mod+Shift+M" = "window-minimize";
        "Mod+Shift+U" = "window-restore-minimized";
        "Mod+Shift+C" = "window-center";
        "Mod+Alt+C" = "column-center";
        "Mod+Shift+D" = "workspace-toggle-show-desktop";
        "Mod+Shift+F" = "window-toggle-windowed-fullscreen";
        "Mod+Ctrl+BackSpace" = "window-focus-last";

      };
    }
    {
      name = "Layouts";
      keybinds = {
        # --- LAYOUTS (SCROLLING / DWINDLE / MASTER / STACKING) ---
        "Mod+Alt+1" = "workspace-set-layout scrolling";
        "Mod+Alt+2" = "workspace-set-layout dwindle";
        "Mod+Alt+3" = "workspace-set-layout master";
        "Mod+Alt+4" = "workspace-set-layout stacking";
        "Mod+Alt+Z" = "workspace-set-layout toggle scrolling dwindle master stacking";
        "Mod+Alt+V" = "layout-toggle-split";
        "Mod+Alt+Equal" = "layout-master-count-increase";
        "Mod+Alt+Minus" = "layout-master-count-decrease";
        "Mod+Alt+Left" = "layout-scroll-left";
        "Mod+Alt+Right" = "layout-scroll-right";
        "Mod+Alt+Up" = "layout-scroll-up";
        "Mod+Alt+Down" = "layout-scroll-down";

      };
    }
    {
      name = "Dimensiones";
      keybinds = {
        # --- ANCHO DE COLUMNAS Y DIMENSIONES (PRESETS) ---
        "Mod+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        "Mod+Ctrl+R" = "window-cycle-secondary-extent";
        "Mod+F" = "window-toggle-maximize";
        "Mod+Ctrl+F" = "window-toggle-maximize-to-edges";
        "Mod+Alt+F" = "window-toggle-fullscreen";

      };
    }
    {
      name = "Consumo de columnas";
      keybinds = {
        # --- CONSUMO Y EXPULSIÓN DE VENTANAS EN COLUMNAS ---
        "Mod+G" = "window-consume-right";
        "Mod+Alt+G" = "window-consume-or-expel-right";
        "Mod+Comma" = "window-consume-or-expel-left";
        "Mod+Period" = "window-consume-or-expel-right";

      };
    }
    {
      name = "Foco";
      keybinds = {
        # --- NAVEGACIÓN DE FOCO (Vim HJKL) ---
        "Mod+H" = "window-focus-left";
        "Mod+J" = "window-focus-down";
        "Mod+K" = "window-focus-up";
        "Mod+L" = "window-focus-right";
        "Mod+Home" = "column-focus-first";
        "Mod+End" = "column-focus-last";

        # Umbriel no combina foco vertical y pestañas: J/K salta el grupo completo.
        "Mod+Ctrl+Tab" = "column-focus-tab-next";
        "Mod+Ctrl+Shift+Tab" = "column-focus-tab-previous";
        "Mod+Ctrl+Page_Up" = "column-move-tab-previous";
        "Mod+Ctrl+Page_Down" = "column-move-tab-next";
        "Mod+Alt+T" = "column-toggle-tab-bar";

      };
    }
    {
      name = "Mover ventanas";
      keybinds = {
        # --- MOVER VENTANAS / COLUMNAS ---
        "Mod+Shift+H" = "column-move-left";
        "Mod+Shift+J" = "window-move-down";
        "Mod+Shift+K" = "window-move-up";
        "Mod+Shift+L" = "column-move-right";
        "Mod+Shift+Home" = "column-move-to-first";
        "Mod+Shift+End" = "column-move-to-last";

      };
    }
    {
      name = "Monitores";
      keybinds = {
        # --- NAVEGACIÓN Y FOCO DE MONITORES ---
        "Mod+Alt+H" = "output-focus-left";
        "Mod+Alt+J" = "output-focus-down";
        "Mod+Alt+K" = "output-focus-up";
        "Mod+Alt+L" = "output-focus-right";
        "Mod+Shift+Alt+H" = "workspace-move-to-output-left";
        "Mod+Shift+Alt+J" = "workspace-move-to-output-down";
        "Mod+Shift+Alt+K" = "workspace-move-to-output-up";
        "Mod+Shift+Alt+L" = "workspace-move-to-output-right";
        "Mod+Ctrl+Alt+H" = "column-move-to-output-left";
        "Mod+Ctrl+Alt+J" = "column-move-to-output-down";
        "Mod+Ctrl+Alt+K" = "column-move-to-output-up";
        "Mod+Ctrl+Alt+L" = "column-move-to-output-right";

      };
    }
    {
      name = "Workspaces";
      keybinds = {
        # --- ESPACIOS DE TRABAJO (ENFOQUE) ---
        "Mod+1" = "workspace-switch --index 1";
        "Mod+2" = "workspace-switch --index 2";
        "Mod+3" = "workspace-switch --index 3";
        "Mod+4" = "workspace-switch --index 4";
        "Mod+5" = "workspace-switch --index 5";
        "Mod+6" = "workspace-switch --index 6";
        "Mod+7" = "workspace-switch --index 7";
        "Mod+8" = "workspace-switch --index 8";
        "Mod+9" = "workspace-switch --index 9";
        "Mod+Tab" = "workspace-previous";
        "Mod+Shift+Tab" = "workspace-next";
        "Mod+Alt+Tab" = "workspace-focus-last";

      };
    }
    {
      name = "Mover columnas";
      keybinds = {
        # --- ESPACIOS DE TRABAJO (MOVER COLUMNA) ---
        "Mod+Shift+1" = "column-move-to-workspace --index 1";
        "Mod+Shift+2" = "column-move-to-workspace --index 2";
        "Mod+Shift+3" = "column-move-to-workspace --index 3";
        "Mod+Shift+4" = "column-move-to-workspace --index 4";
        "Mod+Shift+5" = "column-move-to-workspace --index 5";
        "Mod+Shift+6" = "column-move-to-workspace --index 6";
        "Mod+Shift+7" = "column-move-to-workspace --index 7";
        "Mod+Shift+8" = "column-move-to-workspace --index 8";
        "Mod+Shift+9" = "column-move-to-workspace --index 9";
        "Mod+Page_Up" = "column-move-to-workspace-previous";
        "Mod+Page_Down" = "column-move-to-workspace-next";

      };
    }
    {
      name = "Redimensionar";
      keybinds = {
        # --- REDIMENSIONADO DE VENTANAS ---
        "Mod+Ctrl+H" = "window-modify-primary-extent -0.1";
        "Mod+Ctrl+L" = "window-modify-primary-extent 0.1";
        "Mod+Ctrl+J" = "window-modify-secondary-extent 0.1";
        "Mod+Ctrl+K" = "window-modify-secondary-extent -0.1";

      };
    }
    {
      name = "Zoom";
      keybinds = {
        # --- ZOOM DEL MONITOR BAJO EL PUNTERO ---
        "Mod+Ctrl+WheelUp" = "zoom-in";
        "Mod+Ctrl+WheelDown" = "zoom-out";
        "Mod+Ctrl+0" = "zoom-reset";

      };
    }
    {
      name = "Efectos";
      keybinds = {
        # --- EFECTOS (CAPA MODAL: B borde, W ventana, S pantalla, C cursor) ---
        "Mod+Alt+E" = {
          action = "submap effects";
          repeat = false;
        };
        "submap[effects],b" = {
          action = "effect-border-cycle borders";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],Shift+B" = {
          action = "effect-border-toggle";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],w" = {
          action = "effect-window-cycle windows";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],Shift+W" = {
          action = "effect-window-toggle";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],s" = {
          action = "effect-screen-cycle screens";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],Shift+S" = {
          action = "effect-screen-toggle";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],c" = {
          action = "effect-cursor-cycle cursors";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],Shift+C" = {
          action = "effect-cursor-toggle";
          submap = "reset";
          repeat = false;
        };
        "submap[effects],Escape" = {
          action = "submap reset";
          repeat = false;
        };

      };
    }
    {
      name = "Compartir pantalla";
      keybinds = {
        # --- COMPARTIR PANTALLA (CAPA MODAL) ---
        # Con una captura activa, las acciones piden confirmación antes de cambiar
        # la fuente; las mayúsculas siguen la ventana/monitor enfocado.
        "Mod+Alt+S" = {
          action = "submap screencast";
          repeat = false;
        };
        "submap[screencast],w" = {
          action = "screencast-set-window";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],o" = {
          action = "screencast-set-output";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],Shift+W" = {
          action = "screencast-follow-window";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],Shift+O" = {
          action = "screencast-follow-output";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],s" = {
          action = "screencast-follow-stop";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],c" = {
          action = "screencast-clear";
          submap = "reset";
          repeat = false;
        };
        "submap[screencast],Escape" = {
          action = "submap reset";
          repeat = false;
        };

      };
    }
    {
      name = "Multimedia";
      keybinds = {
        # --- MULTIMEDIA (INTEGRACIÓN IPC NOCTALIA) ---
        "XF86AudioRaiseVolume" = {
          allow_when_locked = true;
          action = "spawn noctalia msg volume-up";
        };
        "XF86AudioLowerVolume" = {
          allow_when_locked = true;
          action = "spawn noctalia msg volume-down";
        };
        "XF86AudioMute" = {
          allow_when_locked = true;
          repeat = false;
          action = "spawn noctalia msg volume-mute";
        };
        "XF86AudioMicMute" = {
          allow_when_locked = true;
          repeat = false;
          action = "spawn noctalia msg mic-mute";
        };
        "Mod+Ctrl+M" = {
          allow_when_locked = true;
          action = "spawn noctalia msg mic-mute";
        };
        "XF86MonBrightnessUp" = {
          allow_when_locked = true;
          action = "spawn noctalia msg brightness-up";
        };
        "XF86MonBrightnessDown" = {
          allow_when_locked = true;
          action = "spawn noctalia msg brightness-down";
        };
        "XF86AudioPlay" = {
          allow_when_locked = true;
          repeat = false;
          action = "spawn noctalia msg media toggle";
        };
        "XF86AudioPause" = {
          allow_when_locked = true;
          repeat = false;
          action = "spawn noctalia msg media toggle";
        };
        "XF86AudioNext" = {
          allow_when_locked = true;
          action = "spawn noctalia msg media next";
        };
        "XF86AudioPrev" = {
          allow_when_locked = true;
          action = "spawn noctalia msg media previous";
        };

      };
    }
    {
      name = "Capturas";
      keybinds = {
        # --- CAPTURAS Y ANOTACIÓN ---
        "Print" = "spawn noctalia msg screenshot-region";
        "Ctrl+Print" = "spawn noctalia msg screenshot-fullscreen pick";
        "Shift+Print" = "spawn noctalia msg screenshot-fullscreen all";
      };
    }
  ];
}
