# Menu commands that scripts and keys call, styled by each theme's rofi config
{ config, lib, pkgs, ... }:
let
  # Reads choices on stdin, one per line. $1 is the prompt.
  select = ''
    rofi -dmenu -i -mesg "$1" \
      -theme-str 'mainbox { children: [ "message", "inputbar", "listview" ]; }' \
      -theme-str 'window { width: 20%; } listview { columns: 1; lines: 3; }' \
      "''${@:2}"
  '';

  password = ''
    rofi -dmenu -password -mesg "sudo password" \
      -theme-str 'mainbox { children: [ "message", "inputbar" ]; }' \
      -theme-str 'window { width: 25%; }' < /dev/null
  '';

  # Like menu-select, for stdin lines that carry an image as their icon
  images = ''
    rofi -dmenu -i -show-icons \
      -theme-str 'window { width: 70%; } listview { columns: 4; lines: 3; flow: horizontal; }' \
      -theme-str 'element { orientation: vertical; } element-icon { size: 10em; }'
  '';

  launch = ''
    if [ -e "''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launcher.rasi" ]; then
      exec rofi -show drun -theme launcher
    fi
    exec rofi -show drun
  '';
in {
  config = lib.mkIf config.custom.hyprland.enable {
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "menu-select" select)
      (pkgs.writeShellScriptBin "menu-password" password)
      (pkgs.writeShellScriptBin "menu-images" images)
      (pkgs.writeShellScriptBin "menu-launch" launch)
    ];
  };
}
