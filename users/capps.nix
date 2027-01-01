{ lib, ... }:

{
  custom = {
    git = {
      enable = true;
      userName = "Capps";
      userEmail = "161258092+RockingCone@users.noreply.github.com";
      signingKey = "~/.ssh/id_ed25519";
    };
    nvf.enable = true;
    bash.enable = true;

    favorites = [
      { name = "Discord"; command = "discordptb"; class = "discord"; icon = "discord"; }
      { name = "Steam"; command = "steam"; class = "steam"; icon = "steam"; }
    ];
    starship.enable = true;
    zen.enable = true;

    dev.enable = true;
    discord.enable = true;
    media.enable = true;
    obsidian.enable = true;
    vivaldi.enable = true;
    vscode.enable = true;
  };

  programs.git.settings.pull.rebase = false;
  programs.starship.settings.add_newline = true;
  home.sessionPath = [ "$HOME/.cargo/bin" ];

  home.stateVersion = "26.05";
}
