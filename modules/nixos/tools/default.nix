{ lib, ... }: {
  imports = [
    ./generations.nix
    ./rebuild.nix
  ];

  options.custom.tools.enable = lib.mkEnableOption "system utility scripts";
}
