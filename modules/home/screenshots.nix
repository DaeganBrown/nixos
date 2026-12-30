{ config, lib, pkgs, osConfig, ... }:
let
  cfg = config.custom.screenshots;
  pictures =
    if config.custom.xdg.enable
    then config.xdg.userDirs.pictures
    else "${config.home.homeDirectory}/pictures";
  dir = "${pictures}/screenshots";

  lua = lib.generators.mkLuaInline;
  toLua = lib.generators.toLua { };
  exec = keys: command: {
    _args = [ keys (lua "hl.dsp.exec_cmd(${toLua command})") ];
  };
  allowCapture = binary: {
    _args = [ (lib.escapeRegex binary) "screencopy" "allow" ];
  };

  hyprshot = lib.getExe pkgs.hyprshot;
  annotate = "${lib.getExe pkgs.satty} --filename -";
in {
  options.custom.screenshots.enable =
    lib.mkEnableOption "screenshot keys and screen capture permissions";

  options.custom.screenshots.dir = lib.mkOption {
    type = lib.types.str;
    default = dir;
    readOnly = true;
    description = "Where screenshots are saved.";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.hyprshot pkgs.satty ];

    home.activation.screenshotDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p "${dir}"
    '';

    xdg.configFile."satty/config.toml".source =
      (pkgs.formats.toml { }).generate "satty.toml" {
        general = {
          fullscreen = false;
          early-exit = false;
          initial-tool = "pointer";
          copy-command = "${pkgs.wl-clipboard}/bin/wl-copy";
          annotation-size-factor = 1;
          output-filename = "${dir}/screenshot-%Y%m%d-%H%M%S.png";
          save-after-copy = false;
          default-hide-toolbars = false;
          primary-highlighter = "block";
          disable-notifications = false;
        };
        font = {
          family = "FiraCode Nerd Font";
          style = "Bold";
        };
      };

    wayland.windowManager.hyprland.settings = {
      # Permission changes only apply after Hyprland restarts
      config.ecosystem.enforce_permissions = true;
      permission = [
        # hyprshot captures through grim
        (allowCapture (lib.getExe pkgs.grim))
        (allowCapture "${osConfig.programs.hyprland.portalPackage}/libexec/.xdg-desktop-portal-hyprland-wrapped")
      ];

      bind = [
        (exec "Print" "${hyprshot} --mode region --raw | ${annotate}")
        (exec "SHIFT + Print" "${hyprshot} --mode window --raw | ${annotate}")
        (exec "ALT + Print" "${hyprshot} --mode active --mode output --output-folder ${dir}")
      ];
    };
  };
}
