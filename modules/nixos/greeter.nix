{ config, lib, pkgs, ... }:
let
  cfg = config.custom.greeter;
in {
  options.custom.greeter = lib.mkOption {
    type = lib.types.nullOr (lib.types.enum [ "tuigreet" ]);
    default = null;
    description = "Login screen. Null boots to a TTY.";
  };

  config = lib.mkIf (cfg == "tuigreet") {
    services.greetd = {
      enable = true;
      settings.default_session.command =
        "${lib.getExe pkgs.tuigreet} --time --asterisks --cmd start-hyprland";
    };
  };
}
