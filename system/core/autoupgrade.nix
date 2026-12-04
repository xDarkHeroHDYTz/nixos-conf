{
  config,
  lib,
  pkgs,
  ...
}:

{
  system.autoUpgrade = {
    enable = true;
    operation = "boot"; # Construye y prepara el arranque sin tocar la sesión en curso

    # Checkout propio para el upgrade: no depende del repo de trabajo del
    # usuario y no se rompe cuando deploy-ally.rsync deja archivos locales.
    flake = "/var/lib/nixos-conf#${config.networking.hostName}";
    # nixpkgs agrega --refresh y --flake para flakes; no hace falta repetirlos.
    flags = [
      "--no-write-lock-file"
      "-L" # Muestra los logs de compilación en el journal
    ];

    dates = "05:00";
    randomizedDelaySec = "45min"; # Retraso aleatorio para evitar picos
  };

  # El checkout vive en /var/lib y es de root. `--ff-only` falla si main
  # divergió en vez de mergear; el primer arranque lo clona.
  systemd.services.nixos-upgrade.preStart = lib.mkBefore ''
    export GIT_TERMINAL_PROMPT=0
    if [ -d /var/lib/nixos-conf/.git ]; then
      ${pkgs.git}/bin/git -C /var/lib/nixos-conf pull --ff-only
    else
      ${pkgs.git}/bin/git clone https://github.com/xDarkHeroHDYTz/nixos-conf.git /var/lib/nixos-conf
    fi
  '';

  # Solo actualiza con el cargador conectado (en la laptop evita compilar con batería).
  # En equipos sin batería, como la PC, systemd da la condición por cumplida.
  systemd.services.nixos-upgrade.unitConfig.ConditionACPower = true;
}
