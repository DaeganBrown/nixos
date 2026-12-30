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
      terminalOpacity = 0.3;
    };
    home-manager.sharedModules = [
      ({ config, lib, ... }: {
        custom.wallpaper.dir =
          lib.mkDefault "${config.home.homeDirectory}/media/wallpapers/tron";
        custom.wallpaper.transition = lib.mapAttrs (_: lib.mkDefault) {
          type = "wipe";
          angle = 30;
          duration = 1.2;
          fps = 60;
        };
      })
    ];
    custom.greeterColors = "container=black;border=cyan;title=lightwhite;greet=blue;text=white;time=cyan;prompt=cyan;input=lightwhite;action=lightblack;button=red";
  };
}
