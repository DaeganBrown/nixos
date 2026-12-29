{ config, lib, pkgs, ... }:
let
  cfg = config.custom.hyprland;
in {
  options.custom.hyprland.enable = lib.mkEnableOption "Hyprland session";

  config = lib.mkIf cfg.enable {
    # From nixpkgs, so Hyprland and the graphics drivers use the same Mesa
    programs.hyprland.enable = true;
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
