{ config, lib, pkgs, ... }:
let
  cfg = config.custom.tools.rebuild;
  notify = "${pkgs.libnotify}/bin/notify-send";

  # Lets sudo ask for the password in a fuzzel box
  askpass = pkgs.writeShellScript "fuzzel-askpass" ''
    fuzzel --dmenu --password --prompt-only "sudo password: "
  '';
in {
  options.custom.tools.rebuild.target = lib.mkOption {
    type = lib.types.str;
    default = config.networking.hostName;
    description = "Name of this machine under nixosConfigurations.";
  };

  config = lib.mkIf config.custom.tools.enable {
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "refresh-nix-config" ''
        cd "$HOME/nixos" || exit 1
        # Set by the button, which has no terminal to type into
        sudo ''${SUDO_ASKPASS:+-A} nixos-rebuild "''${1:-switch}" --flake .#${cfg.target}
      '')

      (pkgs.writeShellScriptBin "refresh-nix-config-button" ''
        SUBCMD=''${1:-switch}
        cd "$HOME/nixos" || {
          ${notify} -t 5000 -u critical "Rebuild Failed" "Could not find nixos config directory"
          exit 1
        }

        ${notify} -t 1000 "Syncing with remote branch..."
        if ! GIT_OUTPUT=$(git pull 2>&1); then
          ${notify} -u critical "Rebuild Failed" "Git pull failed: $GIT_OUTPUT"
          exit 1
        fi
        ${notify} -t 1000 "Git: $GIT_OUTPUT"
        ${notify} -t 1000 "Rebuilding ($SUBCMD)..."

        LOG="''${XDG_RUNTIME_DIR:-/tmp}/nixos-rebuild.log"
        if SUDO_ASKPASS=${askpass} refresh-nix-config "$SUBCMD" >"$LOG" 2>&1; then
          ${notify} -t 5000 "Successfully Built!"
        else
          ${notify} -u critical "Rebuild Failed" "nixos-rebuild $SUBCMD failed, see $LOG"
        fi
      '')

      (pkgs.writeShellScriptBin "nixos-rebuild-menu" ''
        SCREEN_W=$(${pkgs.wlr-randr}/bin/wlr-randr 2>/dev/null \
          | grep -oP '\d+x\d+' | head -1 | cut -dx -f1)

        if [ -z "$SCREEN_W" ]; then
          SCREEN_W=1920
        fi

        if [ "$SCREEN_W" -ge 3840 ]; then
          WIDTH=40; LINES=6; FONT_SIZE=14
        elif [ "$SCREEN_W" -ge 2560 ]; then
          WIDTH=32; LINES=5; FONT_SIZE=12
        else
          WIDTH=24; LINES=4; FONT_SIZE=11
        fi

        CHOICE=$(printf "⬡  SWITCH\n⬡  TEST\n⬡  BOOT" \
          | fuzzel --dmenu \
            --prompt "SYSTEM ❯  " \
            --width "$WIDTH" \
            --lines "$LINES" \
            --font "monospace:size=$FONT_SIZE" \
            --inner-pad 12 \
            --line-height 28)

        case "$CHOICE" in
          *SWITCH*) refresh-nix-config-button switch ;;
          *TEST*)   refresh-nix-config-button test   ;;
          *BOOT*)   refresh-nix-config-button boot   ;;
        esac
      '')
    ];
  };
}
