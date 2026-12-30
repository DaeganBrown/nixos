{ config, lib, pkgs, ... }: {
  options.custom.swaync.enable = lib.mkEnableOption "swaync notifications";

  config = lib.mkIf config.custom.swaync.enable {
    services.swaync.enable = true;
    home.packages = [ pkgs.libnotify ];
  };
}
