{ config, ... }:
let
  c = config.lib.stylix.colors.withHashtag;
  font = "${config.stylix.fonts.sansSerif.name} ${toString config.stylix.fonts.sizes.popups}";
in {
  xdg.configFile."rofi/config.rasi".text = ''
    configuration {
      font: "${font}";
      show-icons: true;
      icon-theme: "${config.stylix.icons.light}";
      terminal: "kitty";
      sort: true;
      sorting-method: "fzf";
      display-drun: "❯ ";
    }

    * {
      background-color: transparent;
      text-color: ${c.base05};
      highlight: ${c.base0A};
      foreground: ${c.base05};
      accent: ${c.base0D};
      background-full: ${c.base00}F2;
    }

    window {
      width: 25%;
      background-color: ${c.base00}E6;
      border: 1px;
      border-color: ${c.base0D};
      border-radius: 10px;
    }

    mainbox { children: [ "inputbar", "listview" ]; padding: 12px; spacing: 8px; }
    inputbar { children: [ "prompt", "entry" ]; spacing: 4px; }
    entry { placeholder: ""; }
    message { padding: 0px; }
    listview { lines: 8; columns: 1; fixed-height: false; scrollbar: false; }
    element { padding: 4px 8px; spacing: 8px; border-radius: 6px; }
    element selected { background-color: ${c.base02}; }
    element-icon { size: 1.4em; }
    element-text { highlight: inherit; }
  '';
}
