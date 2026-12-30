{ config, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/desktop.nix
  ];

  services.resolved.enable = true;
  system.stateVersion = "26.05";

  # GTX 1070: too old for the open driver, and dropped after the 580 series
  hardware.nvidia.open = false;
  hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.legacy_580;

  custom = {
    boot.loader = "systemd-boot";
    theme = "tron-legacy";
    tron-legacy = {
      fontSize = 15;
      barPosition = "bottom";
    };
    gpu.vendor = [ "nvidia" ];
    monitors."HDMI-A-1" = {
      width = 1920;
      height = 1080;
      position = "0x0";
    };
    steam.enable = true;

    users.beanest = {
      admin = true;
      extraGroups = [ "networkmanager" ];
    };
  };
}
