{ config, lib, pkgs, ... }:
let
  cfg = config.custom.greeter;
in {
  options.custom.greeterColors = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    description = "Color string for tuigreet --theme.";
  };

  options.custom.greeter = lib.mkOption {
    type = lib.types.nullOr (lib.types.enum [ "tuigreet" ]);
    default = null;
    description = "Login screen. Null boots to a TTY.";
  };

  config = lib.mkIf (cfg == "tuigreet") {
    services.greetd = {
      enable = true;
      settings.default_session.command =
        "${lib.getExe pkgs.tuigreet} --time --asterisks"
        + lib.optionalString (config.custom.greeterColors != null)
          " --theme ${lib.escapeShellArg config.custom.greeterColors}"
        + " --cmd start-hyprland";
    };

    services.journald.settings.Journal = {
      ForwardToConsole = true;
      TTYPath = "/dev/tty12";
    };

    systemd.services.greetd.serviceConfig = {
      Type = "idle";
      StandardInput = "tty";
      StandardOutput = "tty";
      StandardError = "journal";
      TTYReset = true;
      TTYVHangup = true;
      TTYVTDisallocate = true;
    };
  };
}
