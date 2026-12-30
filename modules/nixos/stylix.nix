{ config, lib, ... }:
let
  cfg = config.custom.stylix;
in {
  # Themes set the palette, fonts, opacity and icons through stylix.*
  options.custom.stylix.enable = lib.mkEnableOption "Stylix styling";
  options.custom.stylix.nvf = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Color Neovim from the Stylix palette.";
  };

  config = lib.mkIf cfg.enable {
    stylix = {
      enable = true;
      autoEnable = false;
    };

    home-manager.sharedModules = [
      {
        stylix.targets = lib.genAttrs [
          "fuzzel"
          "gtk"
          "kitty"
          "mako"
          "qt"
          "waybar"
        ] (_: { enable = lib.mkDefault true; });
      }
    ] ++ lib.optional cfg.nvf
      # Stylix's own nvf target still sets the deprecated vim.theme options
      ({ config, ... }: {
        programs.nvf.settings.vim = {
          theme = {
            enable = true;
            default = "base16";
            themes.base16 = {
              enable = true;
              setupOpts = lib.filterAttrs
                (name: _: builtins.match "base0[0-9A-F]" name != null)
                config.lib.stylix.colors.withHashtag;
            };
          };
          statusline.lualine.setupOpts.options.theme = "base16";
        };
      });
  };
}
