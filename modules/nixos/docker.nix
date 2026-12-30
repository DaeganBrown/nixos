{ config, lib, pkgs, ... }:
let
  cfg = config.custom.docker;
in {
  # Accounts that use Docker also need the "docker" group
  options.custom.docker.enable = lib.mkEnableOption "Docker and Compose";

  config = lib.mkIf cfg.enable {
    virtualisation.docker.enable = true;
    environment.systemPackages = [ pkgs.docker-compose ];
  };
}
