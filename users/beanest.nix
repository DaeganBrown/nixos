{ lib, pkgs, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Beanest";
      # Placeholder until beanest has a git account
      userEmail = "beanest@example.invalid";
      signingKey = "~/.ssh/id_ed25519";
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
  };

  programs.git.settings.pull.rebase = false;
  home.packages = [ pkgs.google-chrome ];

  home.stateVersion = "26.05";
}
