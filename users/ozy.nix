{ pkgs, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Ozymandias";
      userEmail = "149893841+DaeganBrown@users.noreply.github.com";
      signingKey = "~/.ssh/id_ed25519";
    };
    nvf.enable = true;
    hyprland.wallpaper = ../wallpaper/tron-car-landscape.jpg;
  };

  home.packages = with pkgs; [
    (vivaldi.override {
      commandLineArgs = "--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations";
    })
    vscode
  ];

  home.stateVersion = "26.05";
}
