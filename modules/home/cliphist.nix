{ config, lib, pkgs, ... }: {
  options.custom.cliphist.enable = lib.mkEnableOption "clipboard history";

  config = lib.mkIf config.custom.cliphist.enable {
    services.cliphist.enable = true;
    home.packages = [ pkgs.wl-clipboard ];
  };
}
