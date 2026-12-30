{ lib, ... }:
let
  dir = ../../themes;
  names = lib.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir dir));
in
{
  imports = map (n: dir + "/${n}") names;

  options.custom.theme = lib.mkOption {
    type = lib.types.nullOr (lib.types.enum names);
    default = null;
    description = "Machine-wide theme. Null applies none.";
  };
}
