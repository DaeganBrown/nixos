{ config, lib, ... }:
let
  cfg = config.custom.tailscale;
in {
  options.custom.tailscale.enable = lib.mkEnableOption "Tailscale";

  config = lib.mkIf cfg.enable {
    services.tailscale = {
      enable = true;
      openFirewall = true;
    };
  };
}
