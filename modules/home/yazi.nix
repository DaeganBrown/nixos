{ config, lib, ... }:
let
  cfg = config.custom.yazi;
in {
  options.custom.yazi.enable = lib.mkEnableOption "Yazi and fzf with shell integration";

  config = lib.mkIf cfg.enable {
    programs.fzf.enable = true;

    programs.yazi = {
      enable = true;
      settings = {
        opener = {
          play = [ { run = ''vlc "$@"''; orphan = true; for = "unix"; } ];
          edit = [ { run = ''$EDITOR "$@"''; block = true; for = "unix"; } ];
        };
        # Ahead of the defaults, which stay in place for everything else
        open.prepend_rules = [
          { mime = "video/*"; use = "play"; }
          { mime = "text/*"; use = "edit"; }
        ];
      };
    };
  };
}
