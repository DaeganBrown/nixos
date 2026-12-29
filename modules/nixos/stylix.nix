{ config, lib, ... }:
let
  cfg = config.custom.stylix;
in {
  # Themes set the palette, fonts, opacity and icons through stylix.*
  options.custom.stylix.enable = lib.mkEnableOption "Stylix styling";

  config = lib.mkIf cfg.enable {
    stylix = {
      enable = true;
      autoEnable = false;
    };

    home-manager.sharedModules = [
      {
        stylix.targets = lib.genAttrs [
          "fuzzel"
          "gtk"
          "kitty"
          "mako"
          "nvf"
          "qt"
          "waybar"
        ] (_: { enable = lib.mkDefault true; });
      }
    ];
  };
}
