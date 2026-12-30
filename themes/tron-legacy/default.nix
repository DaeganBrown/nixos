{ config, lib, pkgs, ... }:
let
  cfg = config.custom.tron-legacy;
in
{
  options.custom.tron-legacy.fontSize = lib.mkOption {
    type = lib.types.int;
    default = 11;
    description = "Terminal and desktop font size under this theme.";
  };

  options.custom.tron-legacy.barPosition = lib.mkOption {
    type = lib.types.enum [ "top" "bottom" ];
    default = "top";
    description = "Screen edge the bar sits on.";
  };

  config = lib.mkIf (config.custom.theme == "tron-legacy") {
    custom.greeter = lib.mkDefault "tuigreet";
    custom.greeterColors = lib.mkDefault "container=black;border=cyan;title=lightwhite;greet=blue;text=white;time=cyan;prompt=cyan;input=lightwhite;action=lightblack;button=red";

    custom.stylix.enable = lib.mkDefault true;
    stylix = {
      base16Scheme = {
        base00 = "010b13"; # near-black background
        base01 = "0a1628"; # darker panels
        base02 = "0d2137"; # selection/highlights
        base03 = "1a3a5c"; # comments, gutters
        base04 = "4a9eca"; # secondary UI
        base05 = "7fcfff"; # default text (cyan-white)
        base06 = "b3e5ff"; # light text
        base07 = "e0f4ff"; # bright text
        base08 = "ff4f4f"; # errors/warnings (red)
        base09 = "ff9f4f"; # numbers/orange
        base0A = "ffe74f"; # warnings/yellow
        base0B = "4fffb0"; # strings (green)
        base0C = "4fffff"; # regex/escape (cyan)
        base0D = "4fb3ff"; # functions/blue
        base0E = "c77dff"; # keywords (purple)
        base0F = "ff6ec7"; # special/deprecated (magenta)
        base10 = "2a2bbf";
        base11 = "9294f7";
      };

      fonts = {
        monospace = {
          package = pkgs.nerd-fonts.jetbrains-mono;
          name = "JetBrainsMono Nerd Font";
        };
        sizes = {
          terminal = cfg.fontSize;
          desktop = cfg.fontSize;
        };
      };

      opacity = {
        popups = 0.90;
        desktop = 0.85;
      };

      icons = {
        enable = true;
        package = pkgs.papirus-icon-theme;
        dark = "Papirus-Dark";
        light = "Papirus-Light";
      };
    };

    home-manager.sharedModules = [
      ./waybar.nix
      ./scripts.nix
      ./hyprland.nix
    ];
  };
}
