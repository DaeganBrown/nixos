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
    theme = "tron-cybrdots";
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

  custom.ruview = {
    enable = true;
    espSources = [ "192.168.1.0/24" ];
    tailnetName = "ozy-pc.turtle-tilapia.ts.net";
  };

  home-manager.users.ozy.custom.prismlauncher.enable = true;
}
