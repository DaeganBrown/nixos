{ config, lib, ... }: {
  options.custom.bat.enable = lib.mkEnableOption "bat";

  config = lib.mkIf config.custom.bat.enable {
    programs.bat.enable = true;
  };
}
