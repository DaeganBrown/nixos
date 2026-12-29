# USB access rules for hardware. Users also need the "dialout" group.
{ config, lib, pkgs, ... }:
let
  cfg = config.custom.udev;
in {
  options.custom.udev = {
    betaflight.enable = lib.mkEnableOption "flight controller USB access";
    platformio.enable = lib.mkEnableOption "PlatformIO board USB access";
  };

  config = {
    services.udev.packages =
      lib.mkIf cfg.platformio.enable [ pkgs.platformio-core.udev ];

    services.udev.extraRules = lib.mkIf cfg.betaflight.enable ''
      # DFU bootloader mode (STM32)
      SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0664", GROUP="dialout", TAG+="uaccess"

      # DFU bootloader mode (AT32 / Artery MCUs)
      SUBSYSTEM=="usb", ATTRS{idVendor}=="2e3c", ATTRS{idProduct}=="df11", MODE="0664", GROUP="dialout", TAG+="uaccess"

      # Normal runtime mode (STM32 CDC/VCP - covers most FCs)
      SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", MODE="0664", GROUP="dialout", TAG+="uaccess",ENV{ID_MM_DEVICE_IGNORE}="1"
      SUBSYSTEM=="tty", ATTRS{idVendor}=="0483", MODE="0664", GROUP="dialout", TAG+="uaccess",ENV{ID_MM_DEVICE_IGNORE}="1"
    '';
  };
}
