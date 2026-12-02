_:

{
  services = {
    fwupd.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;

    # nixpkgs lo enciende en todo escritorio gráfico (mkDefault) y arrastra
    # 9 módulos TTS: 14,5 MB medidos sin usar lector de pantalla. Reactivar con
    # `services.speechd.enable = true;` si se instala Orca.
    speechd.enable = false;
  };

  # earlyoom ya está activo en los tres hosts: dos OOM killers compitiendo
  # matan procesos de más y mantienen un demonio extra residente.
  systemd.oomd.enable = false;

  security.polkit.enable = true;
  security.rtkit.enable = true;
}
