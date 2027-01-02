{ config, lib, ... }:
let
  cfg = config.custom.gc;
  profiles = "/nix/var/nix/profiles";
in {
  options.custom.gc.enable = lib.mkEnableOption "weekly garbage collection";

  config = lib.mkIf cfg.enable {
    nix.gc = {
      automatic = true;
      dates = "weekly";
    };

    # Deletes system generations over 30 days old, keeping the newest 10
    systemd.services.nix-gc.preStart = ''
      current=$(readlink ${profiles}/system)
      old=$(find ${profiles} -maxdepth 1 -name 'system-*-link' -printf '%f\n' |
        sort -t- -k2,2nr | tail -n +11 |
        while read -r link; do
          [ "$link" = "$current" ] && continue
          find "${profiles}/$link" -maxdepth 0 -mmin +43200 | cut -d- -f2
        done)

      if [ -n "$old" ]; then
        ${config.nix.package}/bin/nix-env --profile ${profiles}/system --delete-generations $old
      fi
    '';
  };
}
