{ config, lib, ... }:
let
  cfg = config.custom.git;
in {
  options.custom.git = {
    enable = lib.mkEnableOption "git setup";

    # Enabling git without options set is an error
    userName = lib.mkOption {
      type = lib.types.str;
      description = "Name recorded on commits.";
    };

    userEmail = lib.mkOption {
      type = lib.types.str;
      description = "Email recorded on commits";
    };

    signingKey = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "SSH key file used for signing. Null skips";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.git = {
      enable = true;
      settings = {
        user = {
          name = cfg.userName;
          email = cfg.userEmail;
          signingkey = lib.mkIf (cfg.signingKey != null) cfg.signingKey;
        };
        gpg.format = lib.mkIf (cfg.signingKey != null) "ssh";
        commit.gpgsign = lib.mkIf (cfg.signingKey != null) (lib.mkDefault true);
        tag.gpgSign = lib.mkIf (cfg.signingKey != null) (lib.mkDefault true);
        pull.rebase = lib.mkDefault true;
        init.defaultBranch = lib.mkDefault "main";
      };
    };
  };
}
