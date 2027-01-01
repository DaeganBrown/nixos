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

    favorites = [
      { name = "Discord"; command = "discordptb"; class = "discord"; icon = "discord"; }
      { name = "Steam"; command = "steam"; class = "steam"; icon = "steam"; }
    ];

    discord.enable = true;
    firefox.enable = true;
    media.enable = true;
    vivaldi.enable = true;
  };

  programs.git.settings.pull.rebase = false;

  home.stateVersion = "26.05";
}
