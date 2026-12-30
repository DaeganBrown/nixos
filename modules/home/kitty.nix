{ config, lib, ... }:
let
  cfg = config.custom.kitty;
in {
  options.custom.kitty.enable = lib.mkEnableOption "kitty terminal";

  config = lib.mkIf cfg.enable {
    programs.kitty = {
      enable = true;
      # A remembered size can reopen as a fullscreen-sized window
      settings.remember_window_size = "no";
    };
  };
}
