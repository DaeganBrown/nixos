{ lib, ... }: {
  options.custom.favorites = lib.mkOption {
    type = lib.types.listOf (lib.types.submodule {
      options = {
        name = lib.mkOption { type = lib.types.str; };
        command = lib.mkOption { type = lib.types.str; };
        class = lib.mkOption { type = lib.types.str; };
        icon = lib.mkOption { type = lib.types.str; };
      };
    });
    default = [ ];
    description = "Apps in the favorites menu, on themes that have one.";
  };
}
