# Follows the system switch, custom.thunar.enable
{ config, lib, osConfig, ... }:
let
  home = config.home.homeDirectory;
in {
  config = lib.mkIf osConfig.custom.thunar.enable {
    gtk.enable = true;
    gtk.gtk3.bookmarks = map (folder: "file://${home}/${folder}") [
      "downloads"
      "docs"
      "media/images"
      "projects"
      "nixos"
    ];
  };
}
