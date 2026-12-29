{ config, lib, pkgs, ... }:
let
  cfg = config.custom.dev;
in {
  options.custom.dev.enable = lib.mkEnableOption "compilers and language tools";

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      rustc
      cargo
      cmake
      gnumake
      gcc
      jdk25_headless
      plantuml
      valgrind
      ruby
    ];
  };
}
