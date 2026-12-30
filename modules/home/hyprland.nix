{ config, lib, pkgs, osConfig, ... }:
let
  cfg = config.custom.hyprland;
  monitors = osConfig.custom.monitors;
  # Stops X11 apps being stretched, and blurred, on a scaled monitor
  scaled = lib.any (m: m.scale > 1.0) (lib.attrValues monitors);
  # Size variables apply to every monitor, so only set them if all are HiDPI
  hiDpi = monitors != { } && lib.all (m: m.scale >= 2.0) (lib.attrValues monitors);

  # Helpers for Home Manager's Lua format
  lua = lib.generators.mkLuaInline;
  toLua = lib.generators.toLua { };
  bind = keys: dispatcher: { _args = [ keys (lua dispatcher) ]; };
  bindWith = flags: keys: dispatcher: { _args = [ keys (lua dispatcher) flags ]; };
  exec = keys: command: bind keys "hl.dsp.exec_cmd(${toLua command})";
  mouseBind = bindWith { mouse = true; };
  mediaKey = key: command:
    bindWith { locked = true; repeating = true; } key "hl.dsp.exec_cmd(${toLua command})";
in {
  options.custom.hyprland = {
    enable = lib.mkEnableOption "Hyprland user config";

    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Image set at login. Null sets none.";
    };

    lockCommand = lib.mkOption {
      type = lib.types.str;
      default = "hyprlock";
      description = "What SUPER+L runs.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprlock.enable = lib.mkDefault true;
    home.packages = lib.optional (cfg.wallpaper != null) pkgs.awww;

    wayland.windowManager.hyprland = {
      enable = true;
      # Installed by the system module
      package = null;
      portalPackage = null;
      configType = "lua";

      settings = {
        monitor = lib.mapAttrsToList (output: m: {
          inherit output;
          inherit (m) position scale;
          mode = "${toString m.width}x${toString m.height}@${toString m.refresh}";
        }) monitors;

        env = lib.mkIf hiDpi [
          { _args = [ "GDK_SCALE" "2" ]; }
          { _args = [ "XCURSOR_SIZE" "32" ]; }
        ];

        config = {
          xwayland.force_zero_scaling = lib.mkIf scaled true;
          misc = {
            disable_hyprland_logo = true;
            force_default_wallpaper = 0;
          };
          input.touchpad.natural_scroll = true;
        };

        on = lib.mkIf (cfg.wallpaper != null) {
          _args = [
            "hyprland.start"
            (lua ''
              function()
                hl.exec_cmd("sleep 0.5 && awww-daemon")
                hl.exec_cmd(${toLua "sleep 1 && awww img ${cfg.wallpaper}"})
              end'')
          ];
        };

        bind = [
          (exec "SUPER + RETURN" "kitty")
          (exec "SUPER + S" "menu-launch")
          (exec "SUPER + E" "thunar")
          (exec "SUPER + L" cfg.lockCommand)
          (bind "SUPER + V" ''hl.dsp.window.float({ action = "toggle" })'')
          (bind "SUPER + D" "hl.dsp.window.close()")
          (bind "SUPER + F" "hl.dsp.window.fullscreen()")
          (bind "SUPER + SHIFT + C" "hl.dsp.window.center()")

          (mouseBind "SUPER + mouse:272" "hl.dsp.window.drag()")
          (mouseBind "SUPER + mouse:273" "hl.dsp.window.resize()")

          (mediaKey "XF86AudioRaiseVolume" "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+")
          (mediaKey "XF86AudioLowerVolume" "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
          (mediaKey "XF86AudioMute" "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
          (mediaKey "XF86MonBrightnessUp" "brightnessctl -e4 -n2 set 5%+")
          (mediaKey "XF86MonBrightnessDown" "brightnessctl -e4 -n2 set 5%-")
        ]
        ++ lib.concatMap (direction: [
          (bind "SUPER + ${direction}" ''hl.dsp.focus({ direction = "${direction}" })'')
          (bind "SUPER + SHIFT + ${direction}" ''hl.dsp.window.move({ direction = "${direction}" })'')
        ]) [ "left" "right" "up" "down" ]
        # code:10 to code:18 are the number row keys 1 to 9
        ++ lib.concatMap (ws: [
          (bind "SUPER + code:${toString (ws + 9)}" "hl.dsp.focus({ workspace = ${toString ws} })")
          (bind "SUPER + SHIFT + code:${toString (ws + 9)}" "hl.dsp.window.move({ workspace = ${toString ws} })")
        ]) (lib.range 1 9);
      };
    };
  };
}
