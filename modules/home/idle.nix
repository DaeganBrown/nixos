{ config, lib, ... }:
let
  cfg = config.custom.idle;
  lock = config.custom.lock;
  lockSession = "loginctl lock-session";
  screen = action: "hyprctl dispatch 'hl.dsp.dpms({ action = \"${action}\" })'";
in {
  options.custom.idle.enable =
    lib.mkEnableOption "locking and screen off when idle, through hypridle";

  config = lib.mkIf cfg.enable {
    services.hypridle = {
      enable = true;
      settings = {
        general = {
          after_sleep_cmd = screen "on";
        } // lib.optionalAttrs lock.enable {
          lock_cmd = lock.command;
          before_sleep_cmd = lockSession;
        };

        listener = lib.optional lock.enable {
          timeout = 600;
          on-timeout = lockSession;
        } ++ [
          {
            timeout = 900;
            on-timeout = screen "off";
            on-resume = screen "on";
          }
        ];
      };
    };
  };
}
