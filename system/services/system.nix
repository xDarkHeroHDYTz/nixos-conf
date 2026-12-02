_:

{
  services = {
    fwupd.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;

    # nixpkgs lo enciende por defecto en todo escritorio gráfico
    # (graphical-desktop.nix, mkDefault). Medido en pc: 14,5 MB, 19 tareas,
    # 9 módulos TTS cargados y 6 zombies (sd_*) sin usar lector de pantalla.
    # Reactivar con `services.speechd.enable = true;` si se instala Orca.
    speechd.enable = false;
  };

  # earlyoom ya está activo en los tres hosts: dos OOM killers compitiendo
  # matan procesos de más y mantienen un demonio extra residente.
  systemd.oomd.enable = false;

  security.polkit.enable = true;
  security.rtkit.enable = true;
}
