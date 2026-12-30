# The cybrdots layout in Tron colors
{ config, lib, pkgs, ... }: {
  config = lib.mkIf (config.custom.theme == "tron-cybrdots") {
    custom.cybrdots = {
      enable = true;
      palette = import ./palette.nix;
      font = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      wallpaper = ../../wallpaper/tron-car-landscape.jpg;
      terminalOpacity = 0.3;
    };
    custom.greeterColors = "container=black;border=cyan;title=lightwhite;greet=blue;text=white;time=cyan;prompt=cyan;input=lightwhite;action=lightblack;button=red";
  };
}
