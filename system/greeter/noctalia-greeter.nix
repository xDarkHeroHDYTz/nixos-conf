{
  config,
  pkgs,
  ...
}:

let
  c = config.lib.stylix.colors.withHashtag;
in
{
  # El greeter corre como `greeter` y lee ~/.face vía AccountsService; el
  # grupo del usuario puede atravesar el home (0710) sin abrirlo al resto.
  users.users.${config.host.primaryUser}.homeMode = "0710";
  users.users.greeter.extraGroups = [ config.users.users.${config.host.primaryUser}.group ];

  # libvirt deja una ACL extendida en el home cuya máscara deja group::---;
  # restaurar el x del grupo para que el greeter pueda atravesarlo.
  system.activationScripts.greeterHomeAcl = {
    deps = [ "users" ];
    text = ''
      ${pkgs.acl}/bin/setfacl -m g::x ${config.users.users.${config.host.primaryUser}.home}
    '';
  };

  # Greeter gráfico de Noctalia sobre greetd para PC y laptop. Ally conserva
  # SDDM porque su sesión Steam/Plasma depende de su autologin.
  services.displayManager.noctalia-greeter = {
    enable = true;

    # Parche local: nombre completo, avatar desde ~/.face y fondos al 80 %.
    package = pkgs.noctalia-greeter.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./noctalia-greeter-local.patch ];
    });

    cursorTheme = {
      package = config.stylix.cursor.package;
      name = config.stylix.cursor.name;
    };

    settings = {
      appearance = {
        scheme = "Synced";
        theme_mode = "dark";
        hide_logo = true;
        scheme_selector_position = "hidden";
        font_family = config.stylix.fonts.sansSerif.name;

        # Paleta Stylix equivalente a la de Noctalia.
        palette = {
          primary = c.base0D;
          on_primary = c.base00;
          secondary = c.base0E;
          on_secondary = c.base00;
          tertiary = c.base0C;
          on_tertiary = c.base00;
          error = c.base08;
          on_error = c.base00;
          surface = c.base00;
          on_surface = c.base05;
          surface_variant = c.base01;
          on_surface_variant = c.base04;
          outline = c.base03;
          shadow = c.base00;
          hover = c.base02;
          on_hover = c.base05;
        };

        wallpaper = {
          path = "${config.stylix.image}";
          fill_mode = "crop";
          blur = 0.5;
          tint = 0.3;
        };
      };

      clock = {
        enabled = true;
        position = "above-panel";
        time_font_size = 72;
        date_font_size = 16;
      };

      cursor.size = config.stylix.cursor.size;
      keyboard.numlock = true;
      session.default = "Umbriel";
      user.default = config.host.primaryUser;
    };
  };
}
