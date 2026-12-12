{ lib, ... }:

{
  options.system.primaryUser = lib.mkOption {
    type = lib.types.str;
    description = "Usuario principal del sistema (derivado del nombre del archivo home, ej: lisandro.nix -> lisandro).";
  };

  config = {
    services = {
      fwupd.enable = true;

      gvfs.enable = true;
      udisks2.enable = true;

      # nixpkgs lo enciende en todo escritorio gráfico (mkDefault) y arrastra
      # 9 módulos TTS: 14,5 MB medidos sin usar lector de pantalla. Reactivar con
      # `services.speechd.enable = true;` si se instala Orca.
      speechd.enable = false;

      # El journal llegó a 2,5 GB. Este tope solo acota el log; la presión de
      # memoria que tumbó a journald se mitiga con earlyoom, no con este límite.
      journald.settings.Journal.SystemMaxUse = "2G";
    };

    # earlyoom ya está activo en los tres hosts: dos OOM killers compitiendo
    # matan procesos de más y mantienen un demonio extra residente.
    systemd.oomd.enable = false;

    security.polkit.enable = true;
    security.rtkit.enable = true;
  };
}
