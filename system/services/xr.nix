{
  pkgs,
  ...
}:

{
  # Servicio de transmisión VR WiVRn
  services.wivrn = {
    enable = true;
    openFirewall = true;
    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };

  # Paquetes de usuario/sistema: capa OpenVR->OpenXR (xrizer) y overlay de escritorio (wayvr)
  environment.systemPackages = with pkgs; [
    xrizer
    wayvr
    pulseaudio
    cage
  ];

  # Apunta OpenVR (SteamVR) hacia xrizer para evitar lanzar SteamVR completo
  environment.sessionVariables = {
    VR_OVERRIDE = "${pkgs.xrizer}/lib/xrizer";
  };
}
