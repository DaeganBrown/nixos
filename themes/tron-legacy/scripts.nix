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
        len=$(echo -n "$text" | wc -c)
        if [ "$len" -gt 40 ]; then
          text=$(echo -n "$text" | cut -c1-37)
          text="$text..."
        fi
        echo "{\"text\": \"$text\", \"class\": \"$active_player\"}"
      fi
    '')
  ];
}
