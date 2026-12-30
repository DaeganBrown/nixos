{ config, lib, ... }: {
  options.custom.cava.enable = lib.mkEnableOption "cava";

  config = lib.mkIf config.custom.cava.enable {
    programs.cava.enable = true;
  };
}
