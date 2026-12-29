# Helpers that the bar calls
{ pkgs, ... }:

{
  home.packages = [
    (pkgs.writeShellScriptBin "open-or-focus" ''
      execCommand=$1
      className=$2
      running=$(hyprctl -j clients | jq -r ".[] | select(.class == \"$className\") | .class")

      if [[ -n "$running" ]]; then
        hyprctl dispatch "hl.dsp.focus({ window = \"class:^($className)$\" })"
      else
        hyprctl dispatch "hl.dsp.exec_cmd(\"$execCommand\")"
      fi
    '')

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

    (pkgs.writeShellScriptBin "countdown" ''
      target="2027-05-29 00:00:00"

      date=${pkgs.coreutils}/bin/date
      now=$($date +%s)
      end=$($date -d "$target" +%s)
      diff=$((end - now))

      if [ "$diff" -le 0 ]; then
        printf '{"text": "🎉", "tooltip": "The day has arrived", "class": "done"}\n'
        exit 0
      fi

      d=$((diff / 86400))
      h=$(( (diff % 86400) / 3600 ))
      m=$(( (diff % 3600) / 60 ))
      s=$((diff % 60))
      pretty=$($date -d "$target" '+%A, %B %-d %Y')

      printf '{"text": "%dd %02dh %02dm %02ds", "tooltip": "%s", "class": "counting"}\n' \
        "$d" "$h" "$m" "$s" "$pretty"
    '')
  ];
}
