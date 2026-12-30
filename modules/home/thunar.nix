# Follows the system switch, custom.thunar.enable
{ config, lib, osConfig, ... }:
let
  home = config.home.homeDirectory;
in {
  config = lib.mkIf osConfig.custom.thunar.enable {
    gtk.enable = true;
    gtk.gtk3.bookmarks = map (folder: "file://${home}/${folder}") (
      (if config.custom.xdg.enable
       then [ "downloads" "docs" "media/images" "projects" ]
       else [ "Downloads" "Pictures" ])
      ++ [ "nixos" ]
    );
  };
}
