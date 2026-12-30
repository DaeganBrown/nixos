{ config, lib, pkgs, ... }:
let
  cfg = config.custom.tools.rebuild;
  notify = "${pkgs.libnotify}/bin/notify-send";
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
        if SUDO_ASKPASS="$(command -v menu-password)" refresh-nix-config "$SUBCMD" >"$LOG" 2>&1; then
          ${notify} -t 5000 "Successfully Built!"
        else
          ${notify} -u critical "Rebuild Failed" "nixos-rebuild $SUBCMD failed, see $LOG"
        fi
      '')

      (pkgs.writeShellScriptBin "nixos-rebuild-menu" ''
        CHOICE=$(printf "⬡  SWITCH\n⬡  TEST\n⬡  BOOT" | menu-select SYSTEM)

        case "$CHOICE" in
          *SWITCH*) refresh-nix-config-button switch ;;
          *TEST*)   refresh-nix-config-button test   ;;
          *BOOT*)   refresh-nix-config-button boot   ;;
        esac
      '')
    ];
  };
}
