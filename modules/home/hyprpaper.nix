{ config, lib, ... }: {
  options.custom.hyprpaper.enable = lib.mkEnableOption "hyprpaper wallpapers";

  config = lib.mkIf config.custom.hyprpaper.enable {
    services.hyprpaper.enable = true;
  };
}
