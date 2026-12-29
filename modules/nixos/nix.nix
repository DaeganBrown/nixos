{ ... }:

{
  nix.settings = {
    experimental-features = [
      "flakes"
      "nix-command"
    ];
    auto-optimise-store = true;
  };

  nixpkgs.config.allowUnfree = true;
}
