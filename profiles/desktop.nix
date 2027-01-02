{ lib, ... }:
let
  on = { enable = lib.mkDefault true; };
in
{
  custom = {
    audio = on;
    fonts = on;
    fwupd = on;
    gc = on;
    graphics = on;
    hyprland = on;
    locale = on;
    networking = on;
    packages = on;
    scrub = on;
    tools = on;
    tailscale = on;
    thunar = on;
  };

  # Home-side switches for every user on a desktop machine
  home-manager.sharedModules = [
    {
      custom = {
        rofi = on;
        hyprland = on;
        idle = on;
        kitty = on;
        lock = on;
        mako = on;
        screenshots = on;
        wallpaper = on;
        waybar = on;
        xdg = on;
      };
    }
  ];
}
