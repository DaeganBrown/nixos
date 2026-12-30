{ config, lib, pkgs, osConfig, ... }:
let
  gpu = osConfig.custom.gpu.vendor;
  package =
    if gpu == [ "amd" ] then pkgs.nvtopPackages.amd
    else if gpu == [ "nvidia" ] then pkgs.nvtopPackages.nvidia
    else pkgs.nvtopPackages.full;
in {
  options.custom.nvtop.enable = lib.mkEnableOption "nvtop GPU monitor";

  config = lib.mkIf config.custom.nvtop.enable {
    home.packages = [ package ];
  };
}
