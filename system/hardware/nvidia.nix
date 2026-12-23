{
  config,
  lib,
  pkgs,
  ...
}:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vulkan-loader
      nvidia-vaapi-driver
    ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # La 620.85.02 (RTX 4070) dio Xid 13/31/32 y cuelgues de GPU/Umbriel/eFootball bajo carga;
    # si reaparece, considerar legacy_580 (LTSB) o un driver más nuevo.
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    modesetting.enable = true;
    powerManagement.enable = true;
    # La 4070 usa módulos abiertos + GSP; el portátil Turing los desactiva sin mkForce.
    open = lib.mkDefault true;
    gsp.enable = lib.mkDefault true;

    moduleParams = {
      nvidia = {
        NVreg_EnableGpuFirmware = lib.mkDefault 1;
        NVreg_TemporaryFilePath = "/var/tmp";
      };
    };

    nvidiaSettings = true;
  };

  # nvidia-sleep.sh usa #!/bin/bash, que no existe en NixOS; sin esto
  # systemd falla al suspender con 203/EXEC.
  systemd.services = {
    nvidia-suspend.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh suspend";
    nvidia-resume.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh resume";
    nvidia-hibernate.serviceConfig.ExecStart = lib.mkForce "${pkgs.bash}/bin/bash ${config.hardware.nvidia.package.out}/bin/nvidia-sleep.sh hibernate";
  };

  # Caché binaria de CUDA (solo en equipos NVIDIA) para evitar compilación local.
  nixpkgs.config = {
    cudaSupport = true;
    nvidia.acceptLicense = true;
  };

  nix.settings = {
    substituters = [ "https://cache.nixos-cuda.org" ];
    trusted-public-keys = [
    "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  programs.gamemode.settings.gpu.nv_powermizer_mode = 1; # Fuerza el máximo rendimiento de la GPU dedicada solo al jugar.

  # --- Aceleración 3D NVIDIA con virgl/Venus ---
  # Con los drivers propietarios de NVIDIA, SPICE + OpenGL (gl=on) falla con EGL_NOT_INITIALIZED.
  # Causa: NVIDIA no expone GBM/EGL compatible con SPICE GL directo.
  #
  #   1. Configuración del host (este archivo):
  #      - virtualisation.libvirtd.qemu.verbatimConfig:
  #          seccomp_sandbox = 0          # necesario para virgl_render_server (Venus)
  #          cgroup_device_acl = [ ... ]  # /dev/nvidia* + /dev/dri/renderD*
  #      - boot.kernelParams (en la config del host): amd_iommu=on o intel_iommu=on
  #        según CPU; iommu=pt siempre.
  #        (IOMMU obligatorio para que cgroup_device_acl aísle GPU/dri)
  #
  #   2. XML de la VM (virt-manager → CPUs → XML):
  #      <graphics type="spice"><listen type="address" address="127.0.0.1"/></graphics>
  #      <graphics type="egl-headless"><gl rendernode="/dev/dri/renderD128"/></graphics>
  #      <video><model type="virtio" heads="1" primary="yes"><acceleration accel3d="yes"/></model></video>
  #      <memoryBacking><source type="memfd"/><access mode="shared"/></memoryBacking>
  #      <qemu:commandline>
  #        <qemu:arg value="-global"/><qemu:arg value="virtio-vga-gl.blob=true"/>
  #        <qemu:arg value="-global"/><qemu:arg value="virtio-vga-gl.hostmem=4G"/>
  #        <qemu:arg value="-global"/><qemu:arg value="virtio-vga-gl.venus=true"/>
  #      </qemu:commandline>
  #      (requiere xmlns:qemu="http://libvirt.org/schemas/domain/qemu/1.0" en <domain>)
  #
  #   3. Controladores del Windows invitado: virtio-win y vgpu3d
  #
  # Aviso: seccomp_sandbox = 0 aplica a TODAS las VMs del host; usar solo VMs
  # confiables (ver también README, Virtualización).
  virtualisation.libvirtd.qemu.verbatimConfig = ''
    seccomp_sandbox = 0
    cgroup_device_acl = [
        "/dev/null", "/dev/full", "/dev/zero",
        "/dev/random", "/dev/urandom",
        "/dev/ptmx", "/dev/kvm",
        "/dev/nvidiactl", "/dev/nvidia0", "/dev/nvidia-modeset",
        "/dev/nvidia-uvm", "/dev/nvidia-uvm-tools",
        "/dev/dri/renderD128", "/dev/dri/renderD129"
    ]
  '';
}
