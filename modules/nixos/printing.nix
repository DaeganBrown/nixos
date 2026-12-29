{ config, lib, pkgs, ... }:
let
  cfg = config.custom.printing;
in {
  options.custom.printing.enable = lib.mkEnableOption "printing and printer discovery";

  config = lib.mkIf cfg.enable {
    services.printing = {
      enable = true;
      drivers = [ pkgs.brlaser pkgs.gutenprint ];
    };
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
  };
}
