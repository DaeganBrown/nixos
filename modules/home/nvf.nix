{ config, lib, inputs, ... }:
let
  cfg = config.custom.nvf;
in {
  imports = [ inputs.nvf.homeManagerModules.default ];

  options.custom.nvf.enable = lib.mkEnableOption "Neovim through nvf";

  config = lib.mkIf cfg.enable {
    home.sessionVariables.EDITOR = "nvim";

    programs.nvf = {
      enable = true;
      settings.vim = {
        options = {
          autoindent = true;
          tabstop = 2;
          shiftwidth = 2;
          softtabstop = 2;
        };

        lsp.enable = true;
        lsp.servers.nixd.settings.nil.nix.autoArchive = true;
        languages = {
          enableTreesitter = true;
          nix.enable = true;
          rust.enable = true;
          clang.enable = true;
          python.enable = true;
          markdown = {
            enable = true;
            extensions.markview-nvim.enable = true;
          };
          css.enable = true;
          json.enable = true;
          yaml.enable = true;
        };

        autocmds = [
          {
            event = [ "FileType" ];
            pattern = [ "markdown" ];
            command = ''
              setlocal tabstop=2
              setlocal shiftwidth=2
              setlocal expandtab
            '';
          }
        ];

        keymaps =
          let
            dirs = [ "h" "j" "k" "l" ];
            split = mode: prefix: d: {
              inherit mode;
              key = "<C-${d}>";
              action = "${prefix}<C-w>${d}";
              silent = true;
              desc = "Move to ${d} split";
            };
          in
          map (split "n" "") dirs
          ++ map (split "t" "<C-\\><C-n>") dirs
          ++ [
            {
              mode = "t";
              key = "<Esc>";
              action = "<C-\\><C-n>";
              silent = true;
              desc = "Leave terminal mode";
            }
          ];

        statusline.lualine.enable = true;
        telescope.enable = true;
        autocomplete.nvim-cmp.enable = true;
      };
    };
  };
}
