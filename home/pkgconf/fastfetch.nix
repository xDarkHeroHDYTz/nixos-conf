{
  config,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag;
in
{
  programs = {
    fastfetch = {
      enable = true;
      settings = {
        "$schema" = "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json";
        logo = {
          type = "builtin";
          height = 15;
          width = 30;
          padding = {
            top = 3;
            left = 3;
          };
        };
        modules = [
          "break"
          {
            type = "custom";
            format = "┌──────────────────────Hardware──────────────────────┐";
          }
          {
            type = "host";
            key = "󰌢  PC";
            keyColor = "${c.base0D}";
          }
          {
            type = "cpu";
            key = "│ ├ ";
            keyColor = "${c.base0D}";
          }
          {
            type = "gpu";
            key = "│ ├󰢮 ";
            keyColor = "${c.base0D}";
          }
          {
            type = "display";
            key = "│ ├󰍹 ";
            keyColor = "${c.base0D}";
          }
          {
            type = "disk";
            key = "│ ├󰋊 ";
            keyColor = "${c.base0D}";
          }
          {
            type = "memory";
            key = "│ ├󰑭 ";
            keyColor = "${c.base0D}";
          }
          {
            type = "swap";
            key = "└ └󰓡 ";
            keyColor = "${c.base0D}";
          }
          {
            type = "custom";
            format = "└────────────────────────────────────────────────────┘";
          }
          "break"
          {
            type = "custom";
            format = "┌──────────────────────Software──────────────────────┐";
          }
          {
            type = "os";
            key = "  OS";
            keyColor = "${c.base0C}";
          }
          {
            type = "kernel";
            key = "│ ├󰌽 ";
            keyColor = "${c.base0C}";
          }
          {
            type = "bios";
            key = "│ ├󰖡 ";
            keyColor = "${c.base0C}";
          }
          {
            type = "packages";
            key = "│ ├󰏗 ";
            keyColor = "${c.base0C}";
          }
          {
            type = "shell";
            key = "└ └󰞷 ";
            keyColor = "${c.base0C}";
          }
          "break"
          {
            type = "de";
            key = "󰧨  DE";
            keyColor = "${c.base0B}";
          }
          {
            type = "wm";
            key = "│ ├󱂬 ";
            keyColor = "${c.base0B}";
          }
          {
            type = "icons";
            key = "│ ├󰀻 ";
            keyColor = "${c.base0B}";
            format = "{1}";
          }
          {
            type = "cursor";
            key = "│ ├󰆿 ";
            keyColor = "${c.base0B}";
          }
          {
            type = "custom";
            key = "│ ├󰛖 ";
           keyColor = "${c.base0B}";
            format = "Sans: ${config.stylix.fonts.sansSerif.name}";
          }
          {
            type = "custom";
            key = "│ ├󰛖 ";
            keyColor = "${c.base0B}";
            format = "Serif: ${config.stylix.fonts.serif.name}";
          }
          {
            type = "custom";
            key = "│ ├󰛖 ";
            keyColor = "${c.base0B}";
            format = "Mono: ${config.stylix.fonts.monospace.name}";
          }
          {
            type = "terminal";
            key = "└ └󰆍 ";
            keyColor = "${c.base0B}";
          }
          {
            type = "custom";
            format = "└────────────────────────────────────────────────────┘";
          }
          {
            type = "colors";
            paddingLeft = 2;
            symbol = "circle";
          }
        ];
      };
    };
  };   
}
