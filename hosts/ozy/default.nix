{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/desktop.nix
  ];


  system.stateVersion = "26.05";

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  custom = {
    boot.loader = "systemd-boot";
    theme = "tron-legacy";
    tron-legacy.fontSize = 10;
    steam.enable = true;
    locale.timeZone = "America/Chicago";
    gpu.vendor = [ "amd" ];
    monitors."HDMI-A-1" = {
      width = 3840;
      height = 2160;
      scale = 2.0;
      position = "0x0";
    };

    users = {
      ozy = {
        admin = true;
        extraGroups = [
          "networkmanager"
          "video"
        ];
      };
    };
  };

  home-manager.users.ozy.custom.prismlauncher.enable = true;
}
