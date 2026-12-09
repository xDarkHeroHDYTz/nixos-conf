{
  pkgs,
  ...
}:

{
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
        verbatimConfig = ''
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
    virtio-win
    vulkan-tools
  ];

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
