# Port of the cybrdots rice (GPL-3.0, see LICENSE)
{ config, lib, pkgs, ... }:
let
  c = import ./palette.nix;
in {
  config = lib.mkIf (config.custom.theme == "cybrdots") {
    custom.greeter = lib.mkDefault "tuigreet";
    custom.greeterColors = lib.mkDefault "container=black;border=red;title=red;greet=red;text=gray;time=cyan;prompt=red;input=white;action=darkgray;button=green";
    custom.menu.backend = "rofi";

    # Gives the login screen's color names the palette's values
    console.colors = [
      c.no0 c.re0 c.gr0 c.ye0 c.bl0 c.vi0 c.cy0 c.wh0
      c.cy1 c.re1 c.gr1 c.ye1 c.bl1 c.vi1 c.cy1 c.wh1
    ];

    fonts.packages = [ pkgs.nerd-fonts.geist-mono pkgs.nerd-fonts.symbols-only ];

    custom.stylix.enable = lib.mkDefault true;
    custom.stylix.nvf = false;
    stylix = {
      base16Scheme = {
        base00 = c.no0; base01 = c.no2; base02 = c.re2; base03 = c.me0;
        base04 = c.wh0; base05 = c.wh0; base06 = c.wh0; base07 = c.wh0;
        base08 = c.re0; base09 = c.or0; base0A = c.ye0; base0B = c.gr0;
        base0C = c.cy0; base0D = c.bl0; base0E = c.vi0; base0F = c.pi0;
      };

      fonts = {
        monospace = {
          package = pkgs.nerd-fonts.geist-mono;
          name = "GeistMono Nerd Font";
        };
        sizes = {
          terminal = 11;
          desktop = 12;
        };
      };

      icons = {
        enable = true;
        package = pkgs.papirus-icon-theme;
        dark = "Papirus-Dark";
        light = "Papirus-Light";
      };
    };

    home-manager.sharedModules = [
      ./apps.nix
      ./hyprland.nix
      ./menus.nix
      ./waybar.nix
    ];
  };
}
