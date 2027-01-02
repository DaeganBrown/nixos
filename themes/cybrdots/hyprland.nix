{ lib, osConfig, ... }:
let
  c = osConfig.custom.cybrdots.palette;
  rgb = color: "rgba(${color}ff)";

  lua = lib.generators.mkLuaInline;
  toLua = lib.generators.toLua { };
  exec = keys: command: {
    _args = [ keys (lua "hl.dsp.exec_cmd(${toLua command})") ];
  };

  # Windows the bar opens on a click
  popup = class: {
    match.class = "^(${lib.escapeRegex class})$";
    float = true;
    center = true;
    size = "(monitor_w*0.6) (monitor_h*0.6)";
  };
in {
  wayland.windowManager.hyprland.settings = {
    config = {
      general = {
        border_size = 1;
        gaps_in = 4;
        gaps_out = 2;
        col = {
          active_border = rgb c.re0;
          inactive_border = "rgba(${c.cy0}00)";
        };
      };

      decoration = {
        rounding = 24;
        # Turns the rounded corners into bevels
        rounding_power = 1.0;
        active_opacity = 1.0;
        inactive_opacity = 1.0;
        dim_inactive = false;
        shadow.enabled = false;
        blur = {
          enabled = true;
          size = 6;
          passes = 4;
          noise = 0.05;
          ignore_opacity = true;
          new_optimizations = true;
          xray = false;
          popups = true;
        };
      };

      animations.enabled = true;

      group = {
        col = {
          border_active = rgb c.re0;
          border_inactive = rgb c.re1;
          border_locked_active = rgb c.vi0;
        };
        groupbar = {
          font_size = 12;
          text_color = rgb c.no0;
          height = 1;
          indicator_height = 24;
          text_offset = -12;
          col = {
            active = rgb c.re0;
            inactive = rgb c.re1;
            locked_active = rgb c.vi0;
          };
        };
      };
    };

    # Only workspace changes animate. Speed is in tenths of a second
    animation = [
      { leaf = "global"; enabled = false; }
      {
        leaf = "workspaces";
        enabled = true;
        speed = 2;
        bezier = "default";
        style = "slide";
      }
    ];

    window_rule = map popup [
      "org.pulseaudio.pavucontrol"
      "nm-connection-editor"
      "popup-btop"
      "popup-nvtop"
    ];

    bind = [
      (exec "SUPER + N" "swaync-client -t -sw")
      (exec "SUPER + SHIFT + V" "rofi-clipboard")
      (exec "SUPER + slash" "rofi-keybinds")
      (exec "SUPER + Print" "rofi-screenshot")
    ];
  };
}
