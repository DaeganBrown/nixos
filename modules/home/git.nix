{ config, lib, ... }:
let
  cfg = config.custom.git;
in {
  options.custom.git = lib.mkOption {
    default = { };
    description = "Git settings
  };

  config = {
    programs.git = {
      
    };
  };
}
