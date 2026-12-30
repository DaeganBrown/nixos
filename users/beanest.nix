{ lib, pkgs, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Beanest";
      # Placeholder until beanest has a git account. Commits are unsigned.
      userEmail = "beanest@example.invalid";
    };
    browser = {
      command = "google-chrome-stable";
      class = "google-chrome";
    };
    nvf.enable = true;
    bash.enable = true;

    discord.enable = true;
    firefox.enable = true;
    media.enable = true;
    vivaldi.enable = true;
    hyprland.wallpaper = lib.mkDefault ../wallpaper/ds1-firelink-shrine.jpg;
  };

  programs.git.settings.pull.rebase = false;
  home.packages = [ pkgs.google-chrome ];

  home.stateVersion = "26.05";
}
