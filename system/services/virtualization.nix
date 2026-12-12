{
  pkgs,
  ...
}:

{
  # ========================================================================
  # NVIDIA + virgl/Venus 3D acceleration setup (resuelto EGL_NOT_INITIALIZED)
  # ========================================================================
  # PROBLEMA: Con drivers NVIDIA propietarios, SPICE + OpenGL (gl=on) falla con:
  #   eglInitialize failed: EGL_NOT_INITIALIZED / render node init failed
  # CAUSA: NVIDIA no expone GBM/EGL compatible con SPICE GL directo.
  #
  # SOLUCIÓN: Dual-graphics (SPICE display + egl-headless para 3D)
  #   1. Host config (este archivo):
  #      - virtualisation.libvirtd.qemu.verbatimConfig:
  #          seccomp_sandbox = 0          # necesario para virgl_render_server (Venus)
  #          cgroup_device_acl = [ ... ]  # /dev/nvidia* + /dev/dri/renderD*
  #      - boot.kernelParams (en host config): amd_iommu=on iommu=pt
  #        (IOMMU obligatorio para que cgroup_device_acl aísle GPU/dri)
  #
  #   2. VM XML (virt-manager → CPUs → XML):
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
  #   3. Windows guest drivers:
  #      - virtio-win (NetKVM, viostor, balloon, qemu-ga...): pkgs.virtio-win
  #      - vgpu3d (WDDM 2.x, Venus/Vulkan/D3D12/OpenGL via Zink):
  #          Descargar .exe de GitHub (fastchain/vgpu3d/releases)
  #          Requiere: bcdedit /set testsigning on + reboot
  #
  # VERIFICACIÓN:
  #   Host: pgrep -af qemu-system | grep -E 'venus|hostmem|blob'
  #   Guest: glxinfo -B → "virgl (NVIDIA...)" / dxdiag → "vgpu VirtIO GPU 3D (WDDM)"
  # ========================================================================

  programs.virt-manager.enable = true;

  virtualisation = {
    libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu;
        vhostUserPackages = with pkgs; [
          virtiofsd
        ];
        swtpm.enable = true;

        # Dispositivos NVIDIA y nodos de render para EGL/VirtIO-3D.
        # cgroup_device_acl da acceso directo a GPU y render nodes.
        # Requiere IOMMU habilitado en el kernel para evitar que una VM
        # comprometida acceda a memoria de GPU del host. Sin IOMMU, esto es
        # un vector de escape de máquina virtual.
        # shortcut: revisar si VFIO mediado es más seguro que ACL directa.
        # seccomp_sandbox = 0: necesario para que virglrenderer inicie
        # virgl_render_server (Venus) y funcione aceleración 3D con NVIDIA.
        verbatimConfig = ''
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
      };
    };
    spiceUSBRedirection.enable = true;
  };

  environment.systemPackages = with pkgs; [
    dnsmasq
    vulkan-tools
    (writeScriptBin "virt-manager-net" ''
      #!/usr/bin/env bash
      # Wrapper: inicia red default al abrir virt-manager, la detiene al cerrar.
      # Uso: virt-manager-net [args...]  (en lugar de virt-manager)
      set -euo pipefail

      NET="default"
      virsh net-start "$NET" >/dev/null 2>&1 || true

      # Trap para limpiar al salir (SIGINT, SIGTERM, EXIT)
      cleanup() {
        virsh net-destroy "$NET" >/dev/null 2>&1 || true
      }
      trap cleanup EXIT INT TERM

      exec virt-manager "$@"
    '')
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
