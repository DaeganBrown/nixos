{ config, lib, ... }:
let
  cfg = config.custom.xdg;
  home = config.home.homeDirectory;
in {
  options.custom.xdg.enable = lib.mkEnableOption "lowercase user directories";

  config = lib.mkIf cfg.enable {
    xdg.userDirs = {
      enable = true;
      createDirectories = true;

      desktop = "${home}/desktop";
      documents = "${home}/docs";
      download = "${home}/downloads";
      music = "${home}/media/music";
      pictures = "${home}/media/images";
      videos = "${home}/media/videos";
      projects = "${home}/projects";
      publicShare = "${home}/public";
      templates = "${home}/templates";
    };
  };
}
