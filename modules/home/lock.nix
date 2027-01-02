{ config, lib, ... }:
let
  cfg = config.custom.lock;
  toLua = lib.generators.toLua { };
in {
  options.custom.lock = {
    enable = lib.mkEnableOption "screen locking with hyprlock on SUPER+L";

    command = lib.mkOption {
      type = lib.types.str;
      default = "pidof hyprlock || hyprlock";
      description = "What locks the screen.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprlock = {
      enable = true;
      settings = {
        background = lib.mkDefault [ { color = "rgb(000000)"; } ];
        input-field = lib.mkDefault [
          {
            size = "300, 50";
            position = "0, 0";
            halign = "center";
            valign = "center";
          }
        ];
      };
    };

    wayland.windowManager.hyprland.settings = {
      # Applies after Hyprland restarts
      permission = [
        {
          _args = [
            (lib.escapeRegex (lib.getExe config.programs.hyprlock.package))
            "screencopy"
            "allow"
          ];
        }
      ];

      bind = [
        {
          _args = [
            "SUPER + L"
            (lib.generators.mkLuaInline "hl.dsp.exec_cmd(${toLua cfg.command})")
          ];
        }
      ];
    };
  };
}
