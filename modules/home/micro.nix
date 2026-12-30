{ config, lib, ... }: {
  options.custom.micro.enable = lib.mkEnableOption "micro editor";

  config = lib.mkIf config.custom.micro.enable {
    programs.micro.enable = true;
  };
}
