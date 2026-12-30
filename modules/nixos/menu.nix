# Menu commands that scripts and keys call, so none of them names a launcher
{ config, lib, pkgs, ... }:
let
  cfg = config.custom.menu;
  rofi = cfg.backend == "rofi";

  # Reads choices on stdin, one per line. $1 is the prompt.
  select = if rofi then ''
    rofi -dmenu -i -mesg "$1" \
      -theme-str 'mainbox { children: [ "message", "inputbar", "listview" ]; }' \
      -theme-str 'window { width: 20%; } listview { columns: 1; lines: 3; }'
  '' else ''
    SCREEN_W=$(${pkgs.wlr-randr}/bin/wlr-randr 2>/dev/null \
      | grep -oP '\d+x\d+' | head -1 | cut -dx -f1)

    if [ "''${SCREEN_W:-1920}" -ge 3840 ]; then
      WIDTH=40; ROWS=6; FONT_SIZE=14
    elif [ "''${SCREEN_W:-1920}" -ge 2560 ]; then
      WIDTH=32; ROWS=5; FONT_SIZE=12
    else
      WIDTH=24; ROWS=4; FONT_SIZE=11
    fi

    fuzzel --dmenu \
      --prompt "$1 ❯  " \
      --width "$WIDTH" \
      --lines "$ROWS" \
      --font "monospace:size=$FONT_SIZE" \
      --inner-pad 12 \
      --line-height 28
  '';

  password = if rofi then ''
    rofi -dmenu -password -mesg "sudo password" \
      -theme-str 'mainbox { children: [ "message", "inputbar" ]; }' \
      -theme-str 'window { width: 25%; }' < /dev/null
  '' else ''
    fuzzel --dmenu --password --prompt-only "sudo password: "
  '';

  launch = if rofi then ''
    if [ -e "''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launcher.rasi" ]; then
      exec rofi -show drun -theme launcher
    fi
    exec rofi -show drun
  '' else ''
    exec fuzzel
  '';
in {
  options.custom.menu.backend = lib.mkOption {
    type = lib.types.enum [ "fuzzel" "rofi" ];
    default = "fuzzel";
    description = "Program behind menu-launch, menu-select and menu-password.";
  };

  config = lib.mkIf config.custom.hyprland.enable {
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "menu-select" select)
      (pkgs.writeShellScriptBin "menu-password" password)
      (pkgs.writeShellScriptBin "menu-launch" launch)
    ];
  };
}
