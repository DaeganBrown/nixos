{ config, lib, ... }:
let
  cfg = config.custom.bash;
in {
  options.custom.bash.enable = lib.mkEnableOption "bash managed by home-manager";

  config = lib.mkIf cfg.enable {
    programs.bash.enable = true;
  };
}
