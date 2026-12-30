# Terminal, editor and command-line tools
{ config, lib, pkgs, osConfig, ... }:
let
  c = osConfig.custom.cybrdots.palette;
  on = { enable = lib.mkDefault true; };
  cfg = osConfig.custom.cybrdots;
  render = import ./render.nix { inherit lib cfg; };

  # Some files call the accent "red", which the terminal keeps for errors
  rgb = color: map (i: toString (lib.fromHexString (builtins.substring i 2 color))) [ 0 2 4 ];
  accentRgb = lib.concatStringsSep ";" (rgb c.re0);

  starship = lib.importTOML ./apps/starship.toml;
in {
  custom = {
    bat = on;
    broot = on;
    cava = on;
    hyprpaper = on;
    micro = on;
    newsboat = on;
    nvtop = on;
    yazi = on;
  };

  # These have their own colors here
  stylix.targets = {
    kitty.enable = false;
    waybar.enable = false;
  };

  services.hyprpaper.settings = {
    splash = false;
    wallpaper = [
      {
        monitor = "";
        path =
          if cfg.wallpaper != null then "${cfg.wallpaper}"
          else "${config.home.homeDirectory}/media/wallpapers/cybrdots";
        fit_mode = "cover";
        # Seconds between wallpapers
        timeout = 600;
      }
    ];
  };

  programs.kitty = {
    font = {
      inherit (cfg.font) name;
      size = 11;
    };
    extraConfig = render.file ./apps/kitty.conf;
    settings = {
      background_opacity = toString cfg.terminalOpacity;
      window_padding_width = 12;
      tab_bar_edge = "bottom";
      tab_bar_style = "powerline";
      tab_powerline_style = "slanted";
      tab_bar_min_tabs = 2;
      cursor_trail = 1;
      cursor_trail_decay = "0.1 0.2";
      cursor_trail_start_threshold = 4;
      confirm_os_window_close = 0;
    };
    keybindings."ctrl+alt+enter" = "launch --cwd=current";
  };

  programs.nvf.settings.vim = {
    theme.enable = false;
    additionalRuntimePaths = [ (render.dir pkgs "cybrcore-nvim" ./nvim) ];
    luaConfigPost = "vim.cmd.colorscheme('cybrcore')";
  };

  programs.starship.settings = starship // {
    palette = "cybr_ship";
    palettes.cybr_ship = lib.mapAttrs (_: color: "#${color}") {
      inherit (c) no0 no1 re0 re2 err0 gr0 gr2 ye0 ye2 bl0 bl2 cy0 cy2 wh0 wh2 me0 me2 or0 or2;
      pu0 = c.vi0;
      pu2 = c.vi2;
    };
  };

  programs.bat = {
    themes.cybrcore = {
      src = pkgs.writeTextDir "cybrcore.tmTheme" (render.file ./apps/cybrcore.tmTheme);
      file = "cybrcore.tmTheme";
    };
    config.theme = "cybrcore";
  };

  programs.btop = {
    enable = true;
    # The system module installs the build with GPU support
    package = null;
    settings.color_theme = "cybrcore";
    themes.cybrcore = render.file ./apps/btop.theme;
  };

  programs.cava.settings.color = {
    gradient = 1;
    gradient_color_1 = "'#${c.re1}'";
    gradient_color_2 = "'#${c.re0}'";
    gradient_color_3 = "'#${c.or0}'";
  };

  programs.broot.settings.skin = lib.mapAttrs
    (_: lib.replaceStrings [ "ansi(1)" "ansi(9)" ]
      [ "rgb(${lib.concatStringsSep ", " (rgb c.re0)})" "rgb(${lib.concatStringsSep ", " (rgb c.re1)})" ])
    (lib.importJSON ./apps/broot-skin.json);

  programs.micro.settings.colorscheme = "cybrcore";

  programs.newsboat.extraConfig =
    lib.replaceStrings [ " red" ] [ " ${c.accent256}" ]
      (builtins.readFile ./apps/newsboat.conf);

  programs.fzf.colors = lib.mapAttrs (_: color: "#${color}") {
    fg = c.re0;
    "fg+" = c.re0;
    "bg+" = c.re2;
    hl = c.cy0;
    "hl+" = c.ye0;
    info = c.bl0;
    marker = c.cy0;
    prompt = c.cy0;
    spinner = c.bl0;
    pointer = c.re0;
    header = c.me0;
    border = c.re1;
    label = "ffffff";
    query = c.cy0;
  } // { bg = "-1"; };

  xdg.configFile = {
    "micro/colorschemes/cybrcore.micro".text = render.file ./apps/cybrcore.micro;
    "yazi/theme.toml".text =
      lib.replaceStrings [ "\"red\"" "\"lightred\"" ] [ "\"#${c.re0}\"" "\"#${c.re1}\"" ]
        (render.file ./apps/yazi.toml);
    "fastfetch/config.jsonc".text =
      lib.replaceStrings [ "\"red\"" "{#31}" ] [ "\"#${c.re0}\"" "{#38;2;${accentRgb}}" ]
        (builtins.readFile ./apps/fastfetch.jsonc);
  };
}
