{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  kernel = config.boot.kernelPackages.kernel;
  pengvinSrc = inputs.pengvin.packages.${pkgs.stdenv.hostPlatform.system}.pengvin.src;
  llvm = pkgs.llvmPackages_23;

  patchedNouveau = pkgs.stdenvNoCC.mkDerivation {
    pname = "pengvin-nouveau";
    version = kernel.version;
    dontUnpack = true;
    dontStrip = true;
    dontPatchELF = true;

    nativeBuildInputs = with pkgs; [
      bash
      git
      coreutils
      gnumake
      gnugrep
      gnused
      gnutar
      findutils
      xz
      bc
      bison
      flex
      perl
      python3
      openssl
      pahole
      llvm.clang-unwrapped
      llvm.llvm
      llvm.lld
    ];

    buildPhase = ''
      runHook preBuild
      export PATH="${llvm.clang-unwrapped}/bin:${llvm.llvm}/bin:${llvm.lld}/bin:$PATH"
      mkdir work
      tar -xf ${kernel.src} -C work --wildcards \
        '*/drivers/gpu/drm/nouveau/*' '*/include/uapi/drm/nouveau_drm.h'
      srcDir=$(echo work/*)
      bash ${pengvinSrc}/patches/nvidia/build-nouveau.sh "$srcDir" "$PWD/nouveau.ko" \
        "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build" "$NIX_BUILD_CORES"
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm644 nouveau.ko "$out/lib/modules/${kernel.modDirVersion}/nouveau.ko"
      runHook postInstall
    '';
  };
in
{
  # Entrada de arranque separada para probar Nouveau parcheado por PengVIn con NVK.
  specialisation.nouveau.configuration = {
    system.nixos.label = lib.mkForce "NixOS-${config.system.nixos.release}-nouveau";
    boot.extraModulePackages = [ patchedNouveau ];
    boot.kernelModules = [ "nouveau" ];
    boot.initrd.kernelModules = lib.mkForce [ ];
    boot.blacklistedKernelModules = lib.mkForce [
      "nvidia"
      "nvidia_drm"
      "nvidia_modeset"
      "nvidia_uvm"
    ];
    services.xserver.videoDrivers = lib.mkForce [ "modesetting" ];
  };
}
