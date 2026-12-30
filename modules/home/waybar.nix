{ config, lib, ... }:
let
  cfg = config.custom.waybar;
in {
  options.custom.waybar.enable = lib.mkEnableOption "Waybar";

  config = lib.mkIf cfg.enable {
    programs.waybar = {
      enable = true;
      systemd.enable = true;
    };
  };
}
