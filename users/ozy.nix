{ lib, pkgs, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Ozymandias";
      userEmail = "149893841+DaeganBrown@users.noreply.github.com";
      signingKey = "~/.ssh/id_ed25519";
    };
    nvf.enable = true;
    bash.enable = true;
    starship.enable = true;
    zen.enable = true;
    xdg.enable = true;
    hyprland.wallpaper = lib.mkDefault ../wallpaper/tron-car-landscape.jpg;
  };

  home.packages = with pkgs; [
    (vivaldi.override {
      commandLineArgs = "--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations";
    })
    vscode
    claude-code
    python3
  ];

  home.stateVersion = "26.05";
}
