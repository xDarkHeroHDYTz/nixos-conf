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

  # No exportar VR_OVERRIDE globalmente: Proton lo propaga a todos los juegos
  # (PROTON_VR_RUNTIME) y los no-VR que cargan OpenVR intentan usar xrizer.
  # WiVRn administra ~/.config/openvr/openvrpaths.vrpath para los juegos VR.
}
