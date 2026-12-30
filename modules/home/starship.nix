{ config, lib, ... }:
let
  cfg = config.custom.starship;
in {
  options.custom.starship.enable = lib.mkEnableOption "Starship prompt";

  config = lib.mkIf cfg.enable {
    programs.starship = {
      enable = true;
      settings.add_newline = lib.mkDefault false;
    };
  };
}
