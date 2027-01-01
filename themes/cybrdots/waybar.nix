{ config, lib, pkgs, osConfig, ... }:
let
  c = osConfig.custom.cybrdots.palette;
  render = import ./render.nix { inherit lib; cfg = osConfig.custom.cybrdots; };
  # By name, in order: the first monitor gets the main bar
  outputs = lib.attrNames osConfig.custom.monitors;
  twoBars = lib.length outputs >= 2;
  laptop = osConfig.services.tlp.enable;
  inherit (osConfig.custom.bar) position;

  # The arrows are cut for a top bar, so a bottom one mirrors them
  flip = lib.replaceStrings [ "<path " ]
    [ ''<path transform="matrix(1 0 0 -1 0 31)" '' ];
  arrows = pkgs.linkFarm "waybar-svg" (map (name: {
    inherit name;
    path = pkgs.writeText name
      ((if position == "bottom" then flip else lib.id)
        (render.file (./waybar/svg + "/${name}")));
  }) (lib.attrNames (builtins.readDir ./waybar/svg)));

  modules = pkgs.writeText "modules.jsonc" (render.file ./waybar/modules.jsonc);

  bar = extra: {
    inherit position;
    include = [ "${modules}" ];
    height = 31;
    layer = "top";
    mode = "dock";
    exclusive = true;
    gtk-layer-shell = true;
    on-scroll-threshold = 1;
    modules-left = [
      "custom/arch"
      "custom/arrow-left-re0"
      "hyprland/workspaces"
    ] ++ lib.optional (config.custom.favorites != [ ]) "custom/favorites" ++ [
      "custom/arrow-left-no1"
    ];
  } // extra;

  mainBar = bar ({
    modules-center = [
      "custom/arrow-right-no1"
      "custom/rebuild"
      "clock#date"
      "custom/arrow-right-gr0"
      "custom/music"
      "custom/arrow-left-gr0"
      "clock#time"
      "custom/notifications"
      "custom/arrow-left-no1"
    ];
    modules-right = [
      "custom/arrow-right-no1"
      "network"
      "hyprland/language"
      "pulseaudio"
    ] ++ lib.optional laptop "custom/drawer";
  } // lib.optionalAttrs twoBars { output = lib.elemAt outputs 0; });

  secondBar = bar {
    output = lib.elemAt outputs 1;
    modules-center = [
      "custom/arrow-right-no1"
      "clock#date"
      "custom/arrow-right-re0"
      "hyprland/window"
      "custom/arrow-left-re0"
      "clock#time"
      "custom/arrow-left-no1"
    ];
    modules-right = [
      "custom/arrow-right-no1"
      "memory"
      "custom/temp-gpu"
      "custom/temp-cpu"
      "custom/notifications"
      "tray"
    ];
  };

  drawer = pkgs.writeText "cybr-drawer.json" (builtins.toJSON {
    include = [ "${modules}" ];
    inherit position;
    height = 31;
    layer = "top";
    exclusive = false;
    modules-right = [
      "custom/arrow-right-no1"
      "backlight"
      "memory"
      "cpu"
      "battery"
    ];
  });

  python = pkgs.python3.withPackages (p: [ p.pygobject3 ]);
  typelibs = lib.makeSearchPath "lib/girepository-1.0"
    [ pkgs.playerctl pkgs.glib.out pkgs.gobject-introspection ];
in {
  programs.waybar = {
    settings = [ mainBar ] ++ lib.optional twoBars secondBar;
    style =
      lib.concatStrings (lib.mapAttrsToList
        (name: value: "@define-color ${name} #${value};\n")
        (removeAttrs c [ "accent256" ]))
      + render.file ./waybar/style.css;
  };

  # The stylesheet points at these by relative path
  xdg.configFile."waybar/svg".source = arrows;

  home.packages = [
    pkgs.networkmanagerapplet

    (pkgs.writeShellScriptBin "cybr-drawer" ''
      pkill -f 'cybr-drawer[.]json' && exit 0

      config=$XDG_RUNTIME_DIR/cybr-drawer.json
      hyprctl -j monitors | jq --slurpfile base ${drawer} '
        (map(select(.focused)) | .[0]) as $m
        | $base[0] + { output: $m.name, "margin-left": ((($m.width / $m.scale) | floor) - 420) }
      ' > "$config"

      exec waybar -c "$config" -s "''${XDG_CONFIG_HOME:-$HOME/.config}/waybar/style.css"
    '')

    (pkgs.writeShellScriptBin "cybr-drawer-status" ''
      class=
      text="Brightness, memory, CPU and battery"
      for battery in /sys/class/power_supply/BAT*; do
        [ -r "$battery/capacity" ] || continue
        level=$(cat "$battery/capacity")
        text="Battery $level%"
        if [ "$(cat "$battery/status")" != Charging ]; then
          if [ "$level" -le 10 ]; then
            class=critical
          elif [ "$level" -le 30 ]; then
            class=warning
          fi
        fi
        break
      done
      printf '{"text": "ok", "tooltip": "%s", "class": "%s"}\n' "$text" "$class"
    '')

    (pkgs.writeShellScriptBin "cybr-mediaplayer" ''
      GI_TYPELIB_PATH=${typelibs} exec ${python}/bin/python3 ${./waybar/mediaplayer.py}
    '')

    (pkgs.writeShellScriptBin "toggle-popup" ''
      # toggle-popup CLASS COMMAND...: closes the window if open, else starts it
      class=$1
      shift
      if hyprctl -j clients | jq -e --arg c "$class" 'any(.[]; .class == $c)' > /dev/null; then
        hyprctl dispatch "hl.dsp.window.close({ window = \"class:^($class)\$\" })"
      else
        exec "$@"
      fi
    '')

    # Found by driver name, since hwmon numbers differ between machines
    (pkgs.writeShellScriptBin "cybr-temp" ''
      case $1 in
        cpu) names="k10temp zenpower coretemp" ;;
        gpu) names="amdgpu nouveau" ;;
      esac

      temp=
      for hwmon in /sys/class/hwmon/hwmon*; do
        case " $names " in
          *" $(cat "$hwmon/name") "*)
            temp=$(( $(cat "$hwmon/temp1_input") / 1000 ))
            break
            ;;
        esac
      done

      if [ -z "$temp" ] && [ "$1" = gpu ] && command -v nvidia-smi > /dev/null; then
        temp=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader | head -1)
      fi
      [ -z "$temp" ] && exit 0

      class=
      [ "$temp" -ge 90 ] && class=critical
      printf '{"text": "%s", "percentage": %s, "class": "%s"}\n' "$temp" "$temp" "$class"
    '')
  ];
}
