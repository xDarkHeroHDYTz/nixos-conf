_:

{
  system.autoUpgrade = {
    enable = true;
    operation = "boot"; # Construye y prepara el arranque sin tocar la sesión en curso

    # GitHub: así el upgrade diario trae también los commits nuevos. El lock se
    # actualiza a mano con `nfu` y se commitea; un flake remoto es de solo lectura.
    flake = "git+https://github.com/xDarkHeroHDYTz/nixos-conf";
    flags = [
      "--refresh" # Ignora la caché de refs y busca el último commit de main
      "--no-write-lock-file"
      "-L" # Muestra los logs de compilación en el journal
    ];

    dates = "05:00";
    randomizedDelaySec = "45min"; # Retraso aleatorio para evitar picos
  };

  # Solo actualiza con el cargador conectado (en la laptop evita compilar con batería).
  # En equipos sin batería, como la PC, systemd da la condición por cumplida.
  systemd.services.nixos-upgrade.unitConfig.ConditionACPower = true;
}
