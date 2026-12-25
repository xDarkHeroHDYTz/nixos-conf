[
  {
    match = {
      app_id = "^steam$";
      title = "^[Nn]otification[Tt]oasts$";
    };
    default_floating = true;
    default_focused = false;
    default_position = {
      x = 12;
      y = 12;
      anchor = "top_right";
    };
  }

  {
    match = {
      app_id = "^EpicGamesLauncher$";
      title = "^[Nn]otifications$";
    };
    default_floating = true;
    default_focused = false;
    default_position = {
      x = 12;
      y = 12;
      anchor = "top_right";
    };
  }

  # El selector de compartición del portal XDG se abre como ventana flotante.
  {
    match = {
      app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
      title = "^Share a screen or window$";
    };
    default_floating = true;
  }
]
