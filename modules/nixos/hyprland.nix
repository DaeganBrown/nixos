{ config, lib, pkgs, inputs, ... }:
let
  cfg = config.custom.hyprland;
in {
  options.custom.hyprland.enable = lib.mkEnableOption "Hyprland session";

  config = lib.mkIf cfg.enable {
    programs.hyprland = {
      enable = true;
      package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    };
    security.wrappers.Hyprland.enable = false;
    # Without this hyprlock cannot check the password
    security.pam.services.hyprlock = { };

    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.common = {
        default = [ "hyprland" "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      };
    };

    environment.sessionVariables.NIXOS_OZONE_WL = "1";
  };
}
