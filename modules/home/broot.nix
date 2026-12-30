{ config, lib, ... }: {
  options.custom.broot.enable = lib.mkEnableOption "broot";

  config = lib.mkIf config.custom.broot.enable {
    programs.broot.enable = true;
  };
}
