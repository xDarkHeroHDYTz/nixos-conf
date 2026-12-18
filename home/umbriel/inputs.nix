_:

{
  programs.umbriel.settings = {
    input = {
      mouse = {
        accel_profile = "flat";
        sensitivity = -0.6;
      };

      touchpad = {
        tap = true;
        natural_scroll = true;
        sensitivity = 0.1;
        accel_profile = "adaptive";
        click_method = "button_areas";
      };

      focus = {
        follows_mouse = "sloppy";
      };

      cursor = {
        follows_focus = true;
      };
    };
  };
}
