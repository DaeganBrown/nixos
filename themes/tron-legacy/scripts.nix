# Helpers that the bar calls
{ pkgs, ... }:

{
  home.packages = [
    (pkgs.writeShellScriptBin "get-media-name" ''
      active_player=""
      for p in $(playerctl -l 2>/dev/null); do
        status=$(playerctl --player="$p" status 2>/dev/null)
        if [ "$status" = "Playing" ]; then
          active_player="$p"
          break
        fi
      done
      if [ -z "$active_player" ]; then
        echo ""
        exit 0
      fi
      title=$(playerctl --player="$active_player" metadata title 2>/dev/null)
      artist=$(playerctl --player="$active_player" metadata artist 2>/dev/null)
      if [ -z "$title" ]; then
        echo ""
      else
        if [ -z "$artist" ]; then
          text="$title"
        else
          text="$artist - $title"
        fi
        if [ "''${#text}" -gt 40 ]; then
          text="''${text:0:37}..."
        fi
        jq -cn --arg text "$text" --arg class "$active_player" '$ARGS.named'
      fi
    '')
  ];
}
