{ config, lib, pkgs, ... }:
let
  cfg = config.custom.media;
in {
  options.custom.media = {
    enable = lib.mkEnableOption "Spotify, VLC and ffmpeg";
    ffmpeg = lib.mkPackageOption pkgs "ffmpeg" { };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.ffmpeg
      pkgs.spotify
      pkgs.vlc
    ];
  };
}
