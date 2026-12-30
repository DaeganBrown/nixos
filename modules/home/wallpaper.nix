# Wallpapers are picked while running, so changing one needs no rebuild
{ config, lib, pkgs, ... }:
let
  inherit (config.custom.wallpaper) dir;

  transition = lib.escapeShellArgs (lib.concatLists (lib.mapAttrsToList
    (name: value: [ "--transition-${name}" (toString value) ])
    config.custom.wallpaper.transition));

  lua = lib.generators.mkLuaInline;
in {
  options.custom.wallpaper = {
    enable = lib.mkEnableOption "wallpaper picker on SUPER+W";
    dir = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/media/wallpapers";
      defaultText = lib.literalExpression ''"~/media/wallpapers"'';
      description = "Folder the picker lists images from.";
    };
    transition = lib.mkOption {
      type = with lib.types; attrsOf (oneOf [ str int float ]);
      default = { };
      example = { type = "grow"; duration = 1; fps = 60; };
      description = "awww's --transition-* flags, named without the prefix.";
    };
  };

  config = lib.mkIf config.custom.wallpaper.enable {
    # The daemon shows the last picked image again when it starts
    services.awww.enable = true;

    home.activation.wallpaperDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p "${dir}"
    '';

    home.packages = [
      (pkgs.writeShellScriptBin "wallpaper-menu" ''
        dir=${lib.escapeShellArg dir}

        images=$(find -L "$dir" -maxdepth 1 -type f \
          \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) \
          -printf '%f\n' | sort)

        if [ -z "$images" ]; then
          ${pkgs.libnotify}/bin/notify-send "No wallpapers" "Put images in $dir"
          exit 0
        fi

        choice=$(while read -r name; do
          printf '%s\0icon\x1f%s/%s\n' "$name" "$dir" "$name"
        done <<< "$images" | menu-images)

        # Sets every monitor
        [ -n "$choice" ] && awww img ${transition} "$dir/$choice"
      '')
    ];

    wayland.windowManager.hyprland.settings.bind = [
      { _args = [ "SUPER + W" (lua ''hl.dsp.exec_cmd("wallpaper-menu")'') ]; }
    ];
  };
}
