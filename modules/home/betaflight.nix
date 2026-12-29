{ config, lib, pkgs, ... }:
let
  cfg = config.custom.betaflight;
in {
  options.custom.betaflight.enable = lib.mkEnableOption "Betaflight web app";

  config = lib.mkIf cfg.enable {
    home.packages = [
      (pkgs.writeShellScriptBin "beta-flight" ''
        exec ${pkgs.chromium}/bin/chromium \
          --app=https://app.betaflight.com \
          --name=Betaflight \
          --class=Betaflight \
          --user-data-dir="$HOME/.config/betaflight-chrome-profile" \
          "$@"
      '')
    ];

    xdg.desktopEntries.beta-flight = {
      name = "Betaflight App";
      genericName = "Flight Controller Configurator";
      exec = "beta-flight";
      icon = "chromium";
      categories = [ "Utility" ];
      terminal = false;
    };
  };
}
