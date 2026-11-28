{ pkgs, ... }:

{
  # --- FIRMWARE ---
  hardware.enableRedistributableFirmware = true;
  hardware.enableAllFirmware = true;

  # Ally X needs:
  # - linux-firmware (amdgpu, mt7922, cs35l41)
  # - sof-firmware (audio DSP)
  # - alsa-firmware (CS35L41 amp firmware)
  hardware.firmware = with pkgs; [
    linux-firmware
    sof-firmware
    alsa-firmware
  ];

  # Audio (pipewire) comes from system/services/audio.nix; the CS35L41 smart
  # amp only needs its firmware, declared above.
  # Bluetooth comes from system/hardware/bluetooth.nix.

  # --- TOUCHSCREEN ---
  # 7-inch 10-point multitouch - needs hid-multitouch and proper calibration
  services.libinput = {
    enable = true;
    touchpad.tapping = false; # No trackpad on Ally
  };

  # --- INPUT DEVICES ---
  # Built-in gamepad (HID) + rear buttons M1/M2 handled by HHD.
  hardware.i2c.enable = true;

  # --- CPU MICROCODE ---
  hardware.cpu.amd.updateMicrocode = true;
}
