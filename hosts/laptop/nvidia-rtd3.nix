{ pkgs, ... }:

# Re-sondeo de NVIDIA al arranque para habilitar RTD3 (ver nvidia-rtd3.sh).
let
  nvidiaRtd3Rebind = pkgs.writeShellApplication {
    name = "nvidia-rtd3-rebind";
    runtimeInputs = with pkgs; [
      systemd
      kmod
      gnugrep
      coreutils
    ];
    text = builtins.readFile ./nvidia-rtd3.sh;
  };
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
      # Si falla, que quede visible en systemctl --failed; el orden no bloquea
      # al display manager.
      ExecStart = "${nvidiaRtd3Rebind}/bin/nvidia-rtd3-rebind";
    };
  };
}
