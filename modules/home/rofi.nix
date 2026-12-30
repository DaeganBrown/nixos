{ config, lib, pkgs, ... }: {
  options.custom.rofi.enable = lib.mkEnableOption "rofi";

  config = lib.mkIf config.custom.rofi.enable {
    home.packages = [ pkgs.rofi ];
  };
}
