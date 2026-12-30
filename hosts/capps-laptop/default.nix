{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/laptop.nix
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;
  system.stateVersion = "26.05";

  environment.systemPackages = with pkgs; [
    mission-planner
    pololu-tic
  ];

  custom = {
    boot.loader = "systemd-boot";
    theme = "tron-legacy";
    tron-legacy = {
      fontSize = 15;
      barPosition = "bottom";
    };
    locale.timeZone = "America/Chicago";
    gpu.vendor = [ "amd" ];
    docker.enable = true;
    steam.enable = true;

    users.capps = {
      admin = true;
      extraGroups = [
        "networkmanager"
        "video"
        "dialout"
        "docker"
      ];
    };
  };

  home-manager.users.capps.custom.embedded.enable = true;
}
