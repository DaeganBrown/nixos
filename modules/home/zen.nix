{ config, lib, inputs, ... }:
let
  cfg = config.custom.zen;
in {
  imports = [ inputs.zen-browser.homeModules.beta ];

  options.custom.zen.enable = lib.mkEnableOption "Zen as the default browser";

  config = lib.mkIf cfg.enable {
    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
      profiles.${config.home.username} = { };
    };
    xdg.mimeApps.enable = true;
  };
}
