{ config, lib, pkgs, ... }:
let
  cfg = config.custom.packages;
  gpu = config.custom.gpu.vendor;
  gpuBtop = pkgs.btop.override {
    rocmSupport = lib.elem "amd" gpu;
    cudaSupport = lib.elem "nvidia" gpu;
  };
in {
  options.custom.packages.enable = lib.mkEnableOption "baseline tools";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      gpuBtop
      direnv
      fastfetch
      file
      fzf
      git
      jq
      baobab
      lazygit
      p7zip
      pavucontrol
      pciutils
      playerctl
      rsync
      ripgrep
      swayimg
      tree
      unixtools.ifconfig
      unzip
      wget
      zathura
      zip
    ];
  };
}
