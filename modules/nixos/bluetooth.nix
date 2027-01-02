{ config, lib, ... }:
let
  cfg = config.custom.bluetooth;
in {
  options.custom.bluetooth.enable = lib.mkEnableOption "Bluetooth, without a GUI";

  config = lib.mkIf cfg.enable {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = lib.mkDefault true;
    };
  };
}
