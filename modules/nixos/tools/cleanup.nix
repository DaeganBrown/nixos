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

  # accent, foreground and background-full come from the theme's rofi config
  theme = pkgs.writeText "nixos-cleanup.rasi" ''
    window { width: 55%; background-color: @background-full; }
    mainbox { children: [ "message", "body" ]; spacing: 8px; padding: 12px; }
    body { orientation: horizontal; spacing: 12px; children: [ "listview", "actions" ]; }
    listview { columns: 1; lines: 11; fixed-height: true; scrollbar: true; }
    body, listview, actions { background-color: transparent; }
    element-icon { enabled: false; }
    element-text { tab-stops: [ 4em, 13em, 20em ]; }
    actions {
      orientation: vertical;
      expand: false;
      spacing: 8px;
      children: [ "button-marked", "button-7", "button-14", "button-30", "button-keep5", "button-keep10", "button-collect" ];
    }
    button-marked, button-7, button-14, button-30, button-keep5, button-keep10, button-collect {
      expand: false;
      padding: 8px 16px;
      border: 1px;
      border-color: @accent;
      background-color: transparent;
      background-image: none;
      text-color: @foreground;
      cursor: pointer;
    }
    button-marked {
      str: "Delete marked";
      action: "kb-custom-1";
    }
    button-7 {
      str: "Delete over 7 days";
      action: "kb-custom-2";
    }
    button-14 {
      str: "Delete over 14 days";
      action: "kb-custom-3";
    }
    button-30 {
      str: "Delete over 30 days";
      action: "kb-custom-4";
    }
    button-keep5 {
      str: "Keep only newest 5";
      action: "kb-custom-5";
    }
    button-keep10 {
      str: "Keep only newest 10";
      action: "kb-custom-6";
    }
    button-collect {
      str: "Free disk space";
      action: "kb-custom-7";
    }
  '';

  menu = pkgs.writeShellScriptBin "nixos-cleanup-menu" ''
    jq=${lib.getExe pkgs.jq}

    pick() {
      menu-select "$1" -theme-str 'window { width: 30%; }'
    }

    as_root() {
      SUDO_ASKPASS="$(command -v menu-password)" sudo -A ${apply} "$@" 2>&1
    }

    # Read once per round: nixos-rebuild list-generations takes seconds
    load() {
      local current booted today name stamp target number days age version mark
      current=$(readlink -f ${profile})
      booted=$(readlink -f /run/booted-system)
      today=$(date -d today\ 00:00 +%s)
      order=() rows=() stamps=() keep=()

      while IFS=$'\t' read -r name stamp target; do
        number=''${name#system-}
        number=''${number%-link}
        stamp=''${stamp%.*}

        days=$(( (today - stamp + 86399) / 86400 ))
        case $days in
          0) age=today ;;
          1) age=yesterday ;;
          *) age="$days days ago" ;;
        esac

        version=''${target##*nixos-system-}
        [[ $version =~ -(v[0-9][0-9.]*)- ]] && version=''${BASH_REMATCH[1]}

        mark=
        [ "$target" = "$booted" ] && mark="(booted)"
        [ "$target" = "$current" ] && mark="(current)"
        [ -n "$mark" ] && keep[number]=1

        order+=("$number")
        stamps[number]=$stamp
        rows[number]="$number"$'\t'"$age"$'\t'"$version"$'\t'"$mark"
      done < <(find "$(dirname ${profile})" -maxdepth 1 -name 'system-*-link' \
        -printf '%f\t%T@\t%l\n' | sort -t- -k2,2nr)
    }

    list() {
      local number
      for number in "''${order[@]}"; do
        printf '%s\n' "''${rows[number]}"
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
        [ -n "''${keep[number]}" ] || numbers+=("$number")
      done

      if [ "''${#numbers[@]}" -eq 0 ]; then
        ${notify} "Nothing to delete"
        return
      fi

      local question="Delete ''${#numbers[@]} generation(s)?"
      for number in "''${numbers[@]:0:10}"; do
        question+=$'\n'"''${rows[number]//$'\t'/  }"
      done
      [ "''${#numbers[@]}" -gt 10 ] &&
        question+=$'\n'"and $(( ''${#numbers[@]} - 10 )) more, the oldest being ''${numbers[-1]}"

      answer=$(printf 'No\nYes, delete\n' | pick "$question")
      [ "$answer" = "Yes, delete" ] || return 0

      if output=$(as_root "''${numbers[@]}"); then
        ${notify} "Deleted ''${#numbers[@]} generation(s)" "Collect garbage to free the space"
      else
        ${notify} -u critical "Cleanup failed" "$(tail -n 3 <<< "$output")"
      fi
    }

    older_than() {
      local cutoff=$(( EPOCHSECONDS - $1 * 86400 )) number
      for number in "''${order[@]}"; do
        [ "''${stamps[number]}" -lt "$cutoff" ] && echo "$number"
      done
    }

    newest_excluded() {
      printf '%s\n' "''${order[@]:$1}"
    }

    declare -a order rows stamps keep
    # A click or Enter marks a row; each button exits with its own code
    while true; do
      load
      marked=$(list | rofi -dmenu -multi-select -no-custom -no-hover-select \
        -me-select-entry "" -me-accept-entry "" -me-accept-custom MousePrimary \
        -kb-accept-entry "" -kb-accept-alt "Return,KP_Enter,Shift+Return" \
        -mesg "NixOS generations. Mark rows to delete them, Esc closes." \
        -theme-str "$(cat ${theme})")
      case $? in
        10) remove $(cut -f1 <<< "$marked") ;;
        11) remove $(older_than 7) ;;
        12) remove $(older_than 14) ;;
        13) remove $(older_than 30) ;;
        14) remove $(newest_excluded 5) ;;
        15) remove $(newest_excluded 10) ;;
        16) collect ;;
        0) ;;
        *) break ;;
      esac
    done
  '';
in {
  config = lib.mkIf config.custom.tools.enable {
    environment.systemPackages = [ menu ];
  };
}
