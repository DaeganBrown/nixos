#!/bin/bash

# variables
read -r seconds _ < /proc/uptime
seconds=${seconds%.*}
uptime="$((seconds / 86400))d $((seconds % 86400 / 3600))h $((seconds % 3600 / 60))m"
shutdown='󰐥'
reboot='󰜉'
suspend='󰤄'
logout='󰍃'
yes='󰸞'
no='󱎘'

rofi_cmd() {
  rofi -dmenu \
    -p "Uptime: $uptime" \
    -mesg "Uptime: $uptime" \
    -theme ~/.config/rofi/scripts/powermenu/style.rasi
}

confirm_cmd() {
  rofi -theme-str 'window {location: center; anchor: center; fullscreen: false; width: 15%;}' \
    -theme-str 'mainbox {children: [ "message", "listview" ];}' \
    -theme-str 'listview {columns: 2; lines: 1;}' \
    -theme-str 'element-text {horizontal-align: 0.5;}' \
    -theme-str 'textbox {horizontal-align: 0.5;}' \
    -dmenu \
    -p 'Confirmation' \
    -mesg 'Confirm' \
    -theme ~/.config/rofi/scripts/powermenu/style.rasi
}

confirm_exit() {
  echo -e "$yes\n$no" | confirm_cmd
}

run_rofi() {
  echo -e "$suspend\n$logout\n$reboot\n$shutdown" | rofi_cmd
}

# Execute Command
run_cmd() {
  selected="$(confirm_exit)"
  if [[ "$selected" == "$yes" ]]; then
    if [[ $1 == '--shutdown' ]]; then
      systemctl poweroff
    elif [[ $1 == '--reboot' ]]; then
      systemctl reboot
    elif [[ $1 == '--suspend' ]]; then
      systemctl suspend
    elif [[ $1 == '--logout' ]]; then
      hyprctl dispatch 'hl.dsp.exit()'
    fi
  else
    exit 0
  fi
}

# Actions
chosen="$(run_rofi)"
if [[ -z "$chosen" ]]; then
  exit 0
fi
case ${chosen} in
$shutdown)
  run_cmd --shutdown
  ;;
$reboot)
  run_cmd --reboot
  ;;
$suspend)
  run_cmd --suspend
  ;;
$logout)
  run_cmd --logout
  ;;
esac
