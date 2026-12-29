{ lib, ... }:
let
  on = { enable = lib.mkDefault true; };
in
{
  custom = {
    audio = on;
    fonts = on;
    graphics = on;
    hyprland = on;
    locale = on;
    networking = on;
    packages = on;
    tools = on;
    tailscale = on;
  };

  # Home-side switches for every user on a desktop machine
  home-manager.sharedModules = [
    {
      custom = {
        fuzzel = on;
        hyprland = on;
        kitty = on;
        mako = on;
        waybar = on;
      };
    }
  ];
}
