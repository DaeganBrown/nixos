{ config, lib, pkgs, ... }:
let
  profile = "/nix/var/nix/profiles/system";
  notify = "${pkgs.libnotify}/bin/notify-send";

  apply = pkgs.writeShellScript "nixos-cleanup-apply" ''
    if [ "$#" -gt 0 ]; then
      nix-env --profile ${profile} --delete-generations "$@" || exit 1
      ${profile}/bin/switch-to-configuration boot || exit 1
    else
      nix-collect-garbage
    fi
  '';

  menu = pkgs.writeShellScriptBin "nixos-cleanup-menu" ''
    jq=${lib.getExe pkgs.jq}

    pick() {
      menu-select "$1" -theme-str 'window { width: 40%; } listview { lines: 10; }' "''${@:2}"
    }

    as_root() {
      SUDO_ASKPASS="$(command -v menu-password)" sudo -A ${apply} "$@" 2>&1
    }

    generations() {
      nixos-rebuild list-generations --json | $jq -r 'sort_by(-.generation)[] | "\(.generation)\t\(.date)"'
    }

    protected() {
      local target
      target=$(readlink -f ${profile}-"$1"-link)
      [ "$target" = "$(readlink -f ${profile})" ] || [ "$target" = "$(readlink -f /run/booted-system)" ]
    }

    describe() {
      local target version mark
      target=$(readlink -f ${profile}-"$1"-link)
      version=$(sed 's/.*nixos-system-[a-z-]*-\(v[0-9]\)/\1/; s/.*nixos-system-//' <<< "$target")
      mark=
      [ "$target" = "$(readlink -f /run/booted-system)" ] && mark="  (booted)"
      [ "$target" = "$(readlink -f ${profile})" ] && mark="  (current)"
      printf '%s  %s  %s%s\n' "$1" "$2" "$version" "$mark"
    }

    list() {
      generations | while IFS=$'\t' read -r number date; do
        describe "$number" "$date"
      done
    }

    collect() {
      if output=$(as_root); then
        ${notify} "Garbage collected" "$(tail -n 1 <<< "$output")"
      else
        ${notify} -u critical "Garbage collection failed" "$(tail -n 3 <<< "$output")"
      fi
    }

    remove() {
      local numbers=() number
      for number in "$@"; do
        protected "$number" || numbers+=("$number")
      done

      if [ "''${#numbers[@]}" -eq 0 ]; then
        ${notify} "Nothing to delete"
        return
      fi

      local shown="''${numbers[*]}"
      if [ "''${#numbers[@]}" -gt 10 ]; then
        shown="between $(printf '%s\n' "''${numbers[@]}" | sort -n | head -n 1) and $(printf '%s\n' "''${numbers[@]}" | sort -n | tail -n 1)"
      fi

      answer=$(printf 'No\nYes, delete\n' | pick "Delete ''${#numbers[@]} generation(s): $shown?")
      [ "$answer" = "Yes, delete" ] || return 0

      if output=$(as_root "''${numbers[@]}"); then
        ${notify} "Deleted ''${#numbers[@]} generation(s)" "Collect garbage to free the space"
      else
        ${notify} -u critical "Cleanup failed" "$(tail -n 3 <<< "$output")"
      fi
    }

    older_than() {
      local cutoff
      cutoff=$(date -d "$1 days ago" +%s)
      generations | while IFS=$'\t' read -r number date; do
        [ "$(date -d "$date" +%s)" -lt "$cutoff" ] && echo "$number"
      done
    }

    case $(printf '%s\n' "View" "Keep last 5" "Keep last 10" "Older than 7 days" \
      "Older than 14 days" "Older than 30 days" "Pick" "Collect garbage" | pick "Generations") in
      "View") list | pick "Generations" > /dev/null ;;
      "Keep last 5") remove $(generations | tail -n +6 | cut -f1) ;;
      "Keep last 10") remove $(generations | tail -n +11 | cut -f1) ;;
      "Older than 7 days") remove $(older_than 7) ;;
      "Older than 14 days") remove $(older_than 14) ;;
      "Older than 30 days") remove $(older_than 30) ;;
      "Pick") remove $(list | pick "Shift+Enter marks several" -multi-select | cut -d' ' -f1) ;;
      "Collect garbage") collect ;;
    esac
  '';
in {
  config = lib.mkIf config.custom.tools.enable {
    environment.systemPackages = [ menu ];
  };
}
