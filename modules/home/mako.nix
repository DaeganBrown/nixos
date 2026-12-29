{ config, lib, pkgs, ... }:
let
  cfg = config.custom.mako;
in {
  options.custom.mako.enable = lib.mkEnableOption "mako notifications";

  config = lib.mkIf cfg.enable {
    services.mako = {
      enable = true;
      settings = {
        default-timeout = 5000;
        # Apply our timeout even when an app asks for its own
        ignore-timeout = 1;
        border-radius = 0;
        border-size = 2;

        # Critical notifications stay until dismissed
        "urgency=critical".default-timeout = 0;
      };
    };
    home.packages = [ pkgs.libnotify ];
  };
}
