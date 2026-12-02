_:

{
  services = {
    fwupd.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;
  };

  # earlyoom ya está activo en los tres hosts: dos OOM killers compitiendo
  # matan procesos de más y mantienen un demonio extra residente.
  systemd.oomd.enable = false;

  security.polkit.enable = true;
  security.rtkit.enable = true;
}
