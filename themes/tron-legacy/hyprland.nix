{ config, ... }:
let
  colors = config.lib.stylix.colors;
in
{
  wayland.windowManager.hyprland.settings = {
    config = {
      general = {
        border_size = 2;
        col = {
          active_border = "rgba(${colors.base07}ee)";
          inactive_border = {
            colors = [ "rgba(${colors.base09}ee)" "rgba(${colors.base08}ee)" ];
            angle = 45;
          };
        };
      };

      decoration = {
        active_opacity = 0.90;
        inactive_opacity = 0.7;
        blur = {
          enabled = true;
          size = 6;
          passes = 2;
          vibrancy = 0.2;
        };
      };

      animations.enabled = true;
    };

    window_rule = [
      {
        match.fullscreen = true;
        border_size = 0;
      }
      {
        match.class = config.custom.browser.class;
        opaque = true;
      }
      {
        match.class = "thunar";
        opacity = "0.85 0.85";
      }
    ];
  };
}
