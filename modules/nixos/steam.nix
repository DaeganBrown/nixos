{ config, lib, pkgs, ... }:
let
  cfg = config.custom.steam;
in {
  options.custom.steam.enable = lib.mkEnableOption "Steam";

  config = lib.mkIf cfg.enable {
    programs.steam = {
      enable = true;
      extraPackages = [ pkgs.webkitgtk_4_1 ];
    };
  };
}
