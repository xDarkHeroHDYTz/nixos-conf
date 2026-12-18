{
  pkgs,
  ...
}:

{
  # Backport del fix upstream d01051e: xrizer 0.6 hace panic al pedir
  # interfaces con OpenXR no disponible (WiVRn apagado). Quitar al actualizar.
  nixpkgs.overlays = [
    (_final: prev: {
      xrizer = prev.xrizer.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./xrizer-clientcore-panic.patch ];
      });
    })
  ];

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
