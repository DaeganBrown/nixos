{ config, lib, ... }:
let
  cfg = config.custom.scratch;
in {
  options.custom.scratch.enable =
    lib.mkEnableOption "deleting files in ~/scratch untouched for 30 days";

  config = lib.mkIf cfg.enable {
    systemd.user.tmpfiles.rules = [ "d %h/scratch 0755 - - 30d" ];
  };
}
