{ config, lib, pkgs, ... }:
let
  cfg = config.custom.embedded;
in {
  options.custom.embedded.enable = lib.mkEnableOption "hardware debugging tools";

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.usbutils ];
  };
}
