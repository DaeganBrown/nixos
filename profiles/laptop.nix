{ lib, pkgs, ... }:

{
  imports = [ ./desktop.nix ];

  services.tlp.enable = lib.mkDefault true;
  hardware.bluetooth.enable = lib.mkDefault true;
  hardware.bluetooth.powerOnBoot = lib.mkDefault true;

  # The brightness keys need this
  environment.systemPackages = [ pkgs.brightnessctl ];

  home-manager.sharedModules = [
    {
      wayland.windowManager.hyprland.settings.gesture = [
        {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        }
      ];
    }
  ];
}
