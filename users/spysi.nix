{ lib, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Spysi";
      userEmail = "266811806+SpysiBrown@users.noreply.github.com";
      signingKey = "~/.ssh/id_ed25519";
    };
    browser = {
      command = "vivaldi";
      class = "vivaldi-stable";
    };
    nvf.enable = true;
    bash.enable = true;

    discord.enable = true;
    firefox.enable = true;
    media.enable = true;
    vivaldi.enable = true;
    hyprland.wallpaper = lib.mkDefault ../wallpaper/tron-blue-bike.jpg;
  };

  programs.git.settings.pull.rebase = false;

  home.stateVersion = "26.05";
}
