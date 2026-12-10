{
  inputs,
  ...
}:

{
  # Plasma Manager: configuración declarativa de Plasma 6.
  imports = [
    inputs.plasma-manager.homeModules.plasma-manager
  ];

  programs.plasma = {
    enable = true;

    # Handheld: entrar directo al escritorio, sin splash.
    workspace.splashScreen.theme = "None";

    # Efectos de composición pesados apagados (iGPU RDNA3, batería).
    kwin.effects = {
      blur.enable = false;
      translucency.enable = false;
    };
  };
}
