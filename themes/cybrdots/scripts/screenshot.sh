# DIR, HYPRSHOT and SATTY are set by menus.nix
theme="$HOME/.config/rofi/scripts/screenshot"
output=""
window=""
folder=""

selected="$(printf '%s\n' "$output" "$window" "$folder" | rofi -dmenu -theme "$theme/style.rasi")"

# Gives the menu time to leave the screen before the capture
case $selected in
  "$output") sleep 0.3; "$HYPRSHOT" --mode active --mode output --raw | "$SATTY" --filename - ;;
  "$window") sleep 0.3; "$HYPRSHOT" --mode window --raw | "$SATTY" --filename - ;;
  "$folder")
    choice="$(ls -t "$DIR" | while read -r name; do
      printf '%s\0icon\x1f%s/%s\n' "$name" "$DIR" "$name"
    done | rofi -dmenu -i -show-icons -theme "$theme/selection-style.rasi")"
    [ -n "$choice" ] && wl-copy --type image/png < "$DIR/$choice"
    ;;
esac
