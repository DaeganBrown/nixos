# Follows the system switch, custom.supernote.enable
{ config, lib, pkgs, osConfig, ... }:
let
  cfg = config.custom.supernote;
  sn = pkgs.callPackage ../../pkgs/supernote-sync {
    gvfs = osConfig.services.gvfs.package;
  };
in {
  options.custom.supernote.timer.enable =
    lib.mkEnableOption "a daily sync when the Supernote is reachable";

  config = lib.mkIf osConfig.custom.supernote.enable {
    home.packages = [ sn ];

    systemd.user = lib.mkIf cfg.timer.enable {
      services.supernote-sync = {
        Unit.Description = "Sync the Supernote";
        Service = {
          Type = "oneshot";
          ExecStart = "${lib.getExe sn} sync --quiet";
        };
      };
      timers.supernote-sync = {
        Unit.Description = "Sync the Supernote daily";
        Timer = {
          OnCalendar = "daily";
          Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
      };
    };
  };
}
