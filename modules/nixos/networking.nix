{ config, lib, ... }:
let
  cfg = config.custom.networking;
in {
  options.custom.networking = {
    enable = lib.mkEnableOption "NetworkManager";
    ipv6.enable = lib.mkEnableOption "IPv6";
  };

  config = lib.mkIf cfg.enable {
    networking.networkmanager.enable = true;
    networking.enableIPv6 = cfg.ipv6.enable;
  };
}
