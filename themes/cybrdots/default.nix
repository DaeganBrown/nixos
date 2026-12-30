# Port of the cybrdots rice (GPL-3.0, see LICENSE)
{ config, lib, pkgs, ... }:
let
  cfg = config.custom.cybrdots;
  c = cfg.palette;
in {
  # Other themes turn this one on and change these
  options.custom.cybrdots = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.custom.theme == "cybrdots";
      description = "Apply the cybrdots layout.";
    };
    palette = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = import ./palette.nix;
      description = "Colors, with the names used in palette.nix.";
    };
    font = {
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.nerd-fonts.geist-mono;
        description = "Package holding the font.";
      };
      name = lib.mkOption {
        type = lib.types.str;
        default = "GeistMono Nerd Font";
        description = "Font for the bar, menus and terminal.";
      };
    };
    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "One image. Null rotates ~/media/wallpapers/cybrdots.";
    };
    terminalOpacity = lib.mkOption {
      type = lib.types.float;
      default = 0.0;
      description = "Kitty background opacity.";
    };
  };

  config = lib.mkIf cfg.enable {
    custom.greeter = lib.mkDefault "tuigreet";
    custom.greeterColors = lib.mkDefault "container=black;border=red;title=red;greet=red;text=gray;time=cyan;prompt=red;input=white;action=darkgray;button=green";
    custom.menu.backend = "rofi";

    # Gives the login screen's color names the palette's values
    console.colors = [
      c.no0 c.err0 c.ok0 c.ye0 c.bl0 c.vi0 c.cy0 c.wh0
      c.cy1 c.err1 c.ok1 c.ye1 c.bl1 c.vi1 c.cy1 c.wh1
    ];

    fonts.packages = [ cfg.font.package pkgs.nerd-fonts.symbols-only ];

    custom.stylix.enable = lib.mkDefault true;
    custom.stylix.nvf = false;
    stylix = {
      base16Scheme = {
        base00 = c.no0; base01 = c.no2; base02 = c.re2; base03 = c.me0;
        base04 = c.wh0; base05 = c.wh0; base06 = c.wh0; base07 = c.wh0;
        base08 = c.err0; base09 = c.or0; base0A = c.ye0; base0B = c.ok0;
        base0C = c.cy0; base0D = c.bl0; base0E = c.vi0; base0F = c.pi0;
      };

      fonts = {
        monospace = {
          inherit (cfg.font) package name;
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
