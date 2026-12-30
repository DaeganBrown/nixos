{ lib, pkgs, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Ozymandias";
      userEmail = "149893841+DaeganBrown@users.noreply.github.com";
      signingKey = "~/.ssh/id_ed25519";
    };
    nvf.enable = true;
    bash.enable = true;
    starship.enable = true;
    zen.enable = true;
    xdg.enable = true;

    dev.enable = true;
    discord.enable = true;
    embedded.enable = true;
    firefox.enable = true;
    godot.enable = true;
    media.enable = true;
    obsidian.enable = true;
    vivaldi.enable = true;
    vscode.enable = true;
    xbox.enable = true;
    hyprland.wallpaper = lib.mkDefault ../wallpaper/tron-car-landscape.jpg;
  };

  home.packages = [
    pkgs.claude-code
    pkgs.python3

    # Shown on the tron-legacy bar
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

  home.stateVersion = "26.05";
}
