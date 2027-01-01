# Rofi, its menus, and notifications
{ config, lib, pkgs, osConfig, ... }:
let
  c = osConfig.custom.cybrdots.palette;

  script = pkgs.writeShellScriptBin;
  render = import ./render.nix { inherit lib; cfg = osConfig.custom.cybrdots; };

  # The key list is read from the binds themselves, so it cannot fall behind
  tidy = text:
    lib.concatStrings (lib.filter lib.isString
      (builtins.split "/nix/store/[^ \"]*/bin/" text));
  describe = bind:
    let
      keys = builtins.elemAt bind._args 0;
      action = tidy (builtins.elemAt bind._args 1).expr;
      command = builtins.match "hl\\.dsp\\.exec_cmd\\(\"(.*)\"\\)" action;
    in
    "${lib.replaceStrings
        (map (n: "code:${toString (n + 9)}") (lib.range 1 9))
        (map toString (lib.range 1 9))
        keys}\t${
      if command != null then builtins.head command
      else lib.removePrefix "hl.dsp." action}";
  openOrFocus = import ../../modules/home/open-or-focus.nix pkgs;
  inherit (config.custom) favorites;
  columns = lib.min 4 (lib.length favorites);
  rows = (lib.length favorites + columns - 1) / columns;
  favoritesMenu = script "rofi-favorites" ''
    choice=$(printf '%s\0icon\x1f%s\n' ${lib.escapeShellArgs
      (lib.concatMap (app: [ app.name app.icon ]) favorites)} |
      rofi -dmenu -format i -theme "$HOME/.config/rofi/launcher.rasi" \
        -theme-str 'window { width: ${toString (columns * 180)}px; } mainbox { children: [ "listview" ]; }' \
        -theme-str 'listview { columns: ${toString columns}; lines: ${toString rows}; }')

    case $choice in
    ${lib.concatStrings (lib.imap0 (i: app: ''
      ${toString i}) exec ${openOrFocus} ${lib.escapeShellArgs [ app.command app.class ]} ;;
    '') favorites)}esac
  '';
  keybinds = pkgs.writeText "keybinds"
    (lib.concatMapStringsSep "\n" describe
      config.wayland.windowManager.hyprland.settings.bind);
in {
  custom = {
    mako.enable = false;
    swaync.enable = true;
    cliphist.enable = true;
  };

  home.packages = lib.optional (favorites != [ ]) favoritesMenu ++ [
    (script "rofi-powermenu" (builtins.readFile ./scripts/powermenu.sh))

    (script "rofi-screenshot" ''
      DIR=${lib.escapeShellArg config.custom.screenshots.dir}
      HYPRSHOT=${lib.getExe pkgs.hyprshot}
      SATTY=${lib.getExe pkgs.satty}
      ${builtins.readFile ./scripts/screenshot.sh}
    '')

    (script "rofi-clipboard" ''
      selection=$(cliphist list | while read -r id rest; do
        printf '%s\0display\x1f%s\n' "$id" "$rest"
      done | rofi -dmenu -theme "$HOME/.config/rofi/scripts/clipboard/style.rasi")

      [ -z "$selection" ] && exit 0
      cliphist decode "$selection" | wl-copy
    '')

    (script "rofi-keybinds" ''
      rofi -dmenu -i -theme-str 'window { width: 50%; } listview { columns: 1; lines: 15; }' \
        < ${keybinds} > /dev/null
    '')
  ];

  xdg.configFile = lib.listToAttrs (map (file: {
    name = "rofi/${file}";
    value.text = render.file (./rofi + "/${file}");
  }) [
    "config.rasi"
    "style.rasi"
    "launcher.rasi"
    "scripts/powermenu/style.rasi"
    "scripts/clipboard/style.rasi"
    "scripts/screenshot/style.rasi"
    "scripts/screenshot/selection-style.rasi"
    "theme/cybrcore.rasi"
  ]);

  services.swaync = {
    settings = lib.importJSON ./swaync/config.json;
    style =
      lib.concatStrings (lib.mapAttrsToList
        (name: value: "@define-color ${name} #${value};\n")
        (removeAttrs c [ "accent256" ] // { gr0tr = "${c.gr0}40"; tr0 = "${c.no0}0d"; panel = "${c.no0}d9"; }))
      + render.file ./swaync/style.css;
  };
}
