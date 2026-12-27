{ config, pkgs, ...}:

{
  wayland.windowManager.hyprland.settings = { 
    monitor = [ 
      "HDMI-A-1, 1920x1080@60, 0x0, 1"
    ];
    xwayland = {
      force_zero_scaling = true;
    };
    env = [
      "GDK_SCALE,2"
      "XCURSOR_SIZE,32"
    ];
  };
}
