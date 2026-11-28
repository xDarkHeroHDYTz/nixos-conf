{ pkgs, lib, ... }:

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

  # --- AUDIO (CS35L41 Smart Amp) ---
  # Requires firmware from linux-firmware: cirrus/cs35l41-dsp1-spk-prot-*.wmfw
  # The amp is on SPI, not HDA - needs proper ACPI _DSD properties
  hardware.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # Configuration handled by wireplumber/alsa-ucm
  };

  # --- BLUETOOTH (MT7922) ---
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Enable = "Source,Sink,Media,Socket";
        Experimental = true;
      };
    };
  };

  # --- TOUCHSCREEN ---
  # 7-inch 10-point multitouch - needs hid-multitouch and proper calibration
  services.libinput = {
    enable = true;
    touchpad.tapping = false; # No trackpad on Ally
  };

  # --- INPUT DEVICES ---
  # Built-in gamepad (HID) + rear buttons M1/M2
  # Handled by InputPlumber via HHD
  hardware.i2c.enable = true;

  # --- SENSORS (BMI323 IMU for gyro) ---
  # Auto-loaded by kernel, exposed via IIO
  # HHD/InputPlumber will configure mount matrix

  # --- POWER BUTTON / FINGERPRINT ---
  # Power button with fingerprint sensor
  # Handled by HHD powerbutton plugin + systemd-logind fallback

  # --- RGB LIGHTING (Joystick rings) ---
  # LED class device: ally:rgb:joystick_rings
  # Controlled by HHD

  # --- MICROSD (UHS-II) ---
  # Standard mmc_block driver

  # --- CPU MICROCODE ---
  hardware.cpu.amd.updateMicrocode = true;

  # --- VIRTUALIZATION (minimal for handheld) ---
  # Disable heavy virtualization services
  virtualisation.libvirtd.enable = false;
}
