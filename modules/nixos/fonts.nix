{ config, lib, pkgs, ... }:
let
  cfg = config.custom.fonts;
in {
  options.custom.fonts.enable = lib.mkEnableOption "baseline fonts";

  config = lib.mkIf cfg.enable {
    fonts.packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
    ];
  };
}
