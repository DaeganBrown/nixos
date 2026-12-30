{ config, lib, ... }:
let
  cfg = config.custom.ethernet-mdr;
in {
  options.custom.ethernet-mdr = {
    enable = lib.mkEnableOption "the static wired profile for the MDR bench network";

    interface = lib.mkOption {
      type = lib.types.str;
      example = "enp2s0";
      description = "Wired interface the profile binds to.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.networkmanager.ensureProfiles.profiles.ethernet-mdr = {
      connection = {
        id = "ethernet-mdr";
        type = "ethernet";
        interface-name = cfg.interface;
        autoconnect = true;
      };
      ipv4 = {
        method = "manual";
        addresses = "192.168.50.66/24";
        ignore-auto-dns = true;
        never-default = true;
        route-metric = 900;
      };
      ipv6.method = "disabled";
    };
  };
}
