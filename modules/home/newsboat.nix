{ config, lib, ... }: {
  options.custom.newsboat.enable = lib.mkEnableOption "newsboat";

  config = lib.mkIf config.custom.newsboat.enable {
    programs.newsboat = {
      enable = true;
      browser = lib.mkDefault config.custom.browser.command;
    };
  };
}
