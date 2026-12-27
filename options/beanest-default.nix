{ ... }:

{
  imports = [ ./options.nix ];

  config = {
    searchEngine = "zen-beta";
    taskbar = {
      position = "bottom";
      fontSize = 15;
    };
    terminal = "kitty";
    theme = "tron";
    wallpaper = "ds1-firelink-shrine.jpg";
    username = "beanest";
  };
}
