{ lib, ... }:

{
  options.custom.monitors = lib.mkOption {
    default = { };
    description = "Monitors on this machine, keyed by output name.";
    example = lib.literalExpression ''
      {
        "HDMI-A-1" = {
          width = 3840;
          height = 2160;
          scale = 2.0;
          position = "0x0";
        };
      }
    '';
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          width = lib.mkOption {
            type = lib.types.int;
            default = 1920;
          };
          height = lib.mkOption {
            type = lib.types.int;
            default = 1080;
          };
          refresh = lib.mkOption {
            type = lib.types.int;
            default = 60;
            description = "Refresh rate in Hz.";
          };
          scale = lib.mkOption {
            type = lib.types.float;
            default = 1.0;
          };
          position = lib.mkOption {
            type = lib.types.str;
            default = "auto";
            example = "3840x0";
            description = "Top-left corner in the layout, or auto.";
          };
        };
      }
    );
  };
}
