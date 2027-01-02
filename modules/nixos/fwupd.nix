{ config, lib, ... }:
let
  cfg = config.custom.fwupd;
in {
  options.custom.fwupd.enable = lib.mkEnableOption "firmware updates through fwupd";

  config = lib.mkIf cfg.enable {
    services.fwupd.enable = true;
  };
}
