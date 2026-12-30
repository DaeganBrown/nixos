{ config, lib, pkgs, ... }:
let
  cfg = config.custom.thunar;
in {
  options.custom.thunar.enable = lib.mkEnableOption "Thunar file manager";

  config = lib.mkIf cfg.enable {
    programs.thunar = {
      enable = true;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-volman
      ];
    };
    programs.xfconf.enable = true;
    # The archive plugin needs an archive manager to call
    environment.systemPackages = [ pkgs.file-roller ];

    services.gvfs.enable = true;
    services.tumbler.enable = true;

    xdg.mime.defaultApplications."inode/directory" = "thunar.desktop";
  };
}
