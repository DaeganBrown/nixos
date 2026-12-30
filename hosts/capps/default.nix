{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/desktop.nix
  ];

  services.resolved.enable = true;
  system.stateVersion = "26.05";

  custom = {
    boot.loader = "systemd-boot";
    theme = "tron-legacy";
    tron-legacy = {
      fontSize = 15;
      barPosition = "bottom";
    };
    locale.timeZone = "America/Chicago";
    gpu.vendor = [ "nvidia" ];
    monitors."HDMI-A-1" = {
      width = 3840;
      height = 2160;
      scale = 2.0;
      position = "0x0";
    };
    steam.enable = true;

    users.capps = {
      admin = true;
      extraGroups = [ "networkmanager" ];
    };
  };

  home-manager.users.capps.custom = {
    orca-slicer.enable = true;
    prismlauncher.enable = true;
  };
}
