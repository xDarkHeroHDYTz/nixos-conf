{ pkgs, ... }:

# Linux 7.3 ejecuta el sondeo de módulos en un kthread con root vacío y el
# driver NVIDIA no puede leer /sys/.../config; sin este re-sondeo, RTD3
# queda deshabilitado (open-gpu-kernel-modules#1507).
let
  nvidiaRtd3Rebind = pkgs.writeShellScript "nvidia-rtd3-rebind" ''
    # udev carga nvidia con libkmod, que ignora las reglas `install` de
    # modprobe.d; por eso el re-sondeo va en un servicio.
    ${pkgs.systemd}/bin/udevadm settle --timeout=10 || true

    if [ ! -d /sys/module/nvidia ]; then
      ${pkgs.kmod}/bin/modprobe --ignore-install nvidia || exit 1
    fi

    for _ in 1 2 3 4 5 6 7 8 9 10; do
      set -- /proc/driver/nvidia/gpus/*/power
      [ -e "$1" ] && break
      ${pkgs.coreutils}/bin/sleep 0.2
    done

    gpus=()
    for p in /proc/driver/nvidia/gpus/*/power; do
      ${pkgs.gnugrep}/bin/grep -qE 'Runtime D3 status: *(Not supported|Disabled by default)' "$p" || continue
      bdf=''${p#/proc/driver/nvidia/gpus/}
      gpus+=("''${bdf%/power}")
    done
    [ ''${#gpus[@]} -eq 0 ] && exit 0

    # nvidia_uvm/modeset/drm mantienen referencias que impiden desvincular
    # la GPU.
    mods=()
    for m in nvidia_drm nvidia_modeset nvidia_uvm; do
      [ -d "/sys/module/$m" ] && mods+=("$m")
    done
    [ ''${#mods[@]} -gt 0 ] && { ${pkgs.kmod}/bin/rmmod "''${mods[@]}" || exit 1; }

    for bdf in "''${gpus[@]}"; do
      echo "$bdf" > /sys/bus/pci/drivers/nvidia/unbind || exit 1
      echo "$bdf" > /sys/bus/pci/drivers/nvidia/bind || exit 1
    done

    [ ''${#mods[@]} -gt 0 ] && { ${pkgs.kmod}/bin/modprobe -a "''${mods[@]}" || exit 1; }
    exit 0
  '';
in
{
  # El valor efectivo sale de hardware.nvidia.moduleParams; este parámetro
  # solo condiciona la unidad.
  boot.kernelParams = [ "nvidia-drm.fbdev=0" ];

  systemd.services.nvidia-rtd3-rebind = {
    description = "Vuelve a probar la GPU NVIDIA para habilitar D3 en Linux 7.3+";
    after = [
      "systemd-modules-load.service"
      "systemd-udev-trigger.service"
    ];
    before = [
      "display-manager.service"
      "greetd.service"
      "ollama.service"
    ];
    wantedBy = [ "multi-user.target" ];
    # Solo aplica con fbdev=0; en la generación anterior nvidia_drm está en
    # uso y rmmod fallaría.
    unitConfig.ConditionKernelCommandLine = "nvidia-drm.fbdev=0";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      # Un fallo no debe abortar nixos-rebuild; el estado real se ve en /proc.
      ExecStart = "-${nvidiaRtd3Rebind}";
    };
  };
}
