{ config, lib, ... }:

{
  config = lib.mkIf (config.custom.theme == "minimal") {
    custom.greeter = lib.mkDefault "tuigreet";

    home-manager.sharedModules = [ ./waybar.nix ];
  };
}
