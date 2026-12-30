# Migration checklist

Sources are in `~/new-nixos`. Delete a line if you no longer want the feature.

## Done

- [x] Boot loader, Nix settings, users
- [x] Networking, locale, audio, graphics drivers, fonts
- [x] Hyprland (system and user), keybinds, monitors, wallpaper
- [x] Greeter, kitty, fuzzel, mako, waybar (basic), nvf, git
- [x] Baseline tools, Tailscale, VS Code, Vivaldi
- [x] Bluetooth, touchpad swipe, brightness keys
- [x] ozy-laptop: chrony, firewall ports, platformio udev, zram, DNS

## Laptop MVP

- [x] Shell: bash, starship, `GITLAB_TOKEN`, `.bash_mdr`
- [x] Zen as default browser
- [x] `claude-code` and `nix-ld`
- [x] User directories (`xdg.nix`)
- [x] Wired network profile `ethernet-mdr`
- [x] Docker, docker-compose, `docker` group
- [x] Betaflight udev rules and app

## ozy and ozy-laptop

- [x] Thunar, with archive, volume and thumbnail support (`thunar.nix`)
- [x] Screenshots: hyprshot, satty (`hyprshot.nix`)
- [x] Screen-capture permissions (`hyprland-core.nix`)
- [x] Printing and printer discovery (`printer.nix`)
- [x] Steam
- [x] Discord
- [x] Obsidian
- [x] Spotify, VLC, ffmpeg (`multi-media.nix`, laptop also `ffmpeg-full`)
- [x] Xbox cloud app (`xbox-app.nix`)
- [x] Blender, Godot (`game-dev.nix`, laptop)
- [x] Prism Launcher, Godot (ozy `home.nix`)
- [x] Firefox
- [x] Yazi and fzf shell integration (laptop `home.nix`)
- [x] Signal, OrcaSlicer, glab (laptop `home.nix`)
- [x] `countdown` script (laptop `home.nix`)
- [x] EdgeTX, EdgeTX Buddy (`betaflight.nix`)
- [x] Dev tools: Rust, C, Java, PlantUML, Valgrind (`dev.nix`)
- [x] Ruby, usbutils
- [x] `android-tools`, `python3`, `distrobox`
- [x] Rebuild scripts and menu, with a password prompt instead of a sudo rule
- [x] `open-or-focus`, `get-media-name` scripts
- [x] Move udev rules into their own modules, so several users can share them
- [x] `backupFileExtension` in `mkHost`

## Tron theme

- [x] Colors, fonts, opacity, icons, GTK and Qt styling
- [x] Hyprland borders, blur, window rules
- [x] Waybar modules and CSS, with `open-or-focus`, `get-media-name`, `countdown`
- [x] Network menu (`networkmanager_dmenu`)
- [x] Greeter colors
- [x] Rebuild button on the bar
- [ ] Swap mako for swaync, with `SUPER+N` for the notification list (after cybrdots)
- [ ] Fish module, to try out
- [ ] Rebuild button on the cybrdots bar, once the theme works

## Other hosts

- [x] capps: host, git, Zen, starship, NVIDIA
- [x] capps-laptop: host, git, Zen
- [x] spysi: host, git, NVIDIA
- [ ] beanest: host, user, 1080p monitor, NVIDIA 580 (`open = false`), resolved, Chrome
- [ ] Server: host, SSH on port 10823, Minecraft restart timer, Docker, Mullvad, Tailscale cert renewal for Caddy, firewall port 8096
- [ ] Installer ISO
