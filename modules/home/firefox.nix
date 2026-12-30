{ config, lib, ... }:
let
  cfg = config.custom.firefox;
in {
  options.custom.firefox.enable = lib.mkEnableOption "Firefox";

  config = lib.mkIf cfg.enable {
    programs.firefox = {
      enable = true;
      configPath = "${config.xdg.configHome}/mozilla/firefox";
      policies.DefaultDownloadDirectory = "\${home}/downloads";
      profiles.${config.home.username} = { };
    };
  };
}
