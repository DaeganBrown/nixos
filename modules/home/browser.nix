# The browser the bar button opens
{ config, lib, ... }:
let
  cfg = config.custom.browser;
in {
  options.custom.browser = {
    command = lib.mkOption {
      type = lib.types.str;
      default = "zen-beta";
      description = "Command that starts the browser.";
    };

    class = lib.mkOption {
      type = lib.types.str;
      default = "zen-beta";
      description = "Window class, used to focus a running browser.";
    };
  };

  config.home.sessionVariables.BROWSER = lib.mkDefault cfg.command;
}
