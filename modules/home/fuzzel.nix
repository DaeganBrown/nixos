{ config, lib, ... }:
let
  cfg = config.custom.fuzzel;
in {
  options.custom.fuzzel.enable = lib.mkEnableOption "fuzzel launcher";

  config = lib.mkIf cfg.enable {
    programs.fuzzel = {
      enable = true;
      # Defaults, so a theme can override any single key
      settings.main = lib.mapAttrs (_: lib.mkDefault) {
        terminal = "kitty";
        width = 25;
        lines = 8;
        prompt = "❯  ";
      };
    };
  };
}
