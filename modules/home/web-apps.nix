# Websites opened as their own app window, each with a separate browser profile
{ config, lib, pkgs, ... }:
let
  apps = {
    betaflight = {
      command = "beta-flight";
      url = "https://app.betaflight.com";
      class = "Betaflight";
      profile = "betaflight";
      name = "Betaflight App";
      genericName = "Flight Controller Configurator";
      category = "Utility";
    };
    edgetx = {
      command = "edgetx-buddy";
      url = "https://buddy.edgetx.org";
      class = "EdgeTXBuddy";
      profile = "edgetx-buddy";
      name = "EdgeTX Buddy";
      genericName = "RC Transmitter Configurator";
      category = "Utility";
      extraPackages = [ pkgs.edgetx ];
    };
    xbox = {
      command = "xbox-app";
      url = "https://www.xbox.com/play";
      class = "Xbox";
      profile = "xbox";
      name = "Xbox";
      genericName = "Xbox Cloud Gaming & Party Chat";
      category = "Game";
    };
  };
  enabled = lib.filterAttrs (key: _: config.custom.${key}.enable) apps;

  launcher = app: pkgs.writeShellScriptBin app.command ''
    exec ${pkgs.chromium}/bin/chromium \
      --app=${app.url} \
      --name=${app.class} \
      --class=${app.class} \
      --user-data-dir="$HOME/.config/${app.profile}-chrome-profile" \
      "$@"
  '';
in {
  options.custom = lib.mapAttrs (_: app: {
    enable = lib.mkEnableOption app.name;
  }) apps;

  config = {
    home.packages = lib.concatMap
      (app: [ (launcher app) ] ++ app.extraPackages or [ ])
      (lib.attrValues enabled);

    xdg.desktopEntries = lib.mapAttrs' (_: app: lib.nameValuePair app.command {
      inherit (app) name genericName;
      exec = app.command;
      icon = "chromium";
      categories = [ app.category ];
      terminal = false;
    }) enabled;
  };
}
