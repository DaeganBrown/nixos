# Apps that need nothing beyond being installed
{ config, lib, pkgs, ... }:
let
  apps = {
    blender = pkgs.blender;
    discord = pkgs.discord-ptb;
    godot = pkgs.godot_4;
    obsidian = pkgs.obsidian;
    orca-slicer = pkgs.orca-slicer;
    prismlauncher = pkgs.prismlauncher;
    signal = pkgs.signal-desktop;
    vivaldi = pkgs.vivaldi.override {
      commandLineArgs = "--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations";
    };
    vscode = pkgs.vscode;
  };
in {
  options.custom = lib.mapAttrs (name: _: {
    enable = lib.mkEnableOption name;
  }) apps;

  config.home.packages =
    lib.attrValues (lib.filterAttrs (name: _: config.custom.${name}.enable) apps);
}
