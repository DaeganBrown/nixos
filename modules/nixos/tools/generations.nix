{ config, lib, pkgs, ... }: {
  config = lib.mkIf config.custom.tools.enable {
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "check-builds" ''
        nix-env --list-generations --profile /nix/var/nix/profiles/system
      '')
    ];
  };
}
