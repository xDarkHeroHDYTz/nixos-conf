{
  pkgs,
  ...
}:

let
  audientUsbFix = pkgs.writeShellApplication {
    name = "audient-usb";
    runtimeInputs = with pkgs; [
      coreutils
      util-linux
    ];
    text = builtins.readFile ./audient.sh;
  };

  audientUdev = pkgs.writeTextDir "etc/udev/rules.d/50-audient-power.rules" ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="2708", TEST=="power/control", ATTR{power/control}="on"
  '';
in
{
  services.udev.packages = [ audientUdev ];

  powerManagement = {
    powerDownCommands = ''
      ${audientUsbFix}/bin/audient-usb pre
    '';
    resumeCommands = ''
      ${audientUsbFix}/bin/audient-usb post
    '';
  };
}
