{ pkgs, config, osConfig, ... }:

let
  browser = config.custom.browser;
  openOrFocus = import ../../modules/home/open-or-focus.nix pkgs;
in
{
  home.packages = [ pkgs.networkmanager_dmenu ];

  programs.waybar = {
    enable = true;
    systemd = {
      enable = true;
    };
    settings.mainBar = {
      layer = "top";
      position = osConfig.custom.bar.position;
      mode = "dock";
      margin-left = 10;
      margin-right = 10;
      margin-top = 7;
      margin-bottom = 0;
      exclusive = true;
      passthrough = false;
      gtk-layer-shell = true;
      reload_style_on_change = true;

      modules-left = [
        "custom/smallspacer"
        "hyprland/workspaces"
        "custom/smallspacer"
        "custom/steam"
        "custom/smallspacer"
        "custom/browser"
        "custom/smallspacer"
        "custom/discord"
        "custom/smallspacer"
        "custom/stoat"
        "custom/smallspacer"
        "custom/refresh"
        "custom/smallspacer"
        "custom/media"
        "custom/smallspacer"
      ];
      modules-center = [
        "custom/smallspacer"
        "hyprland/window"
        "custom/smallspacer"
      ];
      modules-right = [
        "custom/countdown"
        "custom/smallspacer"
        "group/tray"
        "network"
        "group/audio"
        "group/backlight"
        "memory"
        "cpu"
        "clock"
        "custom/notification"
        "battery"
        "custom/smallspacer"
      ];

      #=============#
      #= Multi Use =#
      #=============#
      "custom/smallspacer" = {
        format = " ";
        interval = "once";
        tooltip = false;
      };
      "custom/spacer" = {
        format = "|";
        interval = "once";
        tooltip = false;
      };
      "custom/menu" = {
        format = "󰅁";
        tooltip = false;
      };
      #================#
      #= Left Modules =#
      #================#
      "hyprland/workspaces" = {
        format = "{icon}";
        format-icons = {
          default = "";
          active = ""; 
        };
      };
      "custom/steam" = {
        format = "  ";
        on-click = "${openOrFocus} steam steam";
        tooltip  = true;
        tooltip-format = "Steam";
      };
      "custom/browser" = {
        format = "  ";
        on-click = "${openOrFocus} ${browser.command} ${browser.class}";
        tooltip = true;
        tooltip-format = browser.command;
      };
      "custom/discord" = {
        format = "  ";
        on-click = "${openOrFocus} discordptb discord-ptb";
        tooltip = true;
        tooltip-format = "Discord";
      };
      "custom/stoat" = {
        format = " 󱌧 ";
        on-click = "${openOrFocus} stoat-desktop stoat";
        tooltip = true;
        tooltip-format = "Stoat";
      };
      "custom/refresh" = {
        format = "  ";
        on-click = "nixos-rebuild-menu";
        on-click-right = "refresh-nix-config-button";
        tooltip = true;
        tooltip-format = "Left: rebuild menu | Right: quick switch";
      };
      "custom/media" = {
        format = "{text}";
        exec = "get-media-name";
        exec-if = "playerctl --all-players status 2>/dev/null | grep -qE 'Playing'";
        tooltip = false;
        return-type = "json";
        escape = true;
        interval = 3;
      };
      #==================#
      #= Center Modules =#
      #==================#
      "hyprland/window" = {
        format = "<span weight='bold' >{class}</span>";
        max-length = 120;
        icon = false;
        icon-size = 13;
      };
      #=================#
      #= Right Modules =#
      #=================#
      "custom/countdown" = {
        exec = "${config.home.profileDirectory}/bin/countdown";
        return-type = "json";
        interval = 1;
        format = "{}";
        tooltip = true;
      };
      "group/tray" = {
        orientation = "horizontal";
        drawer = {
          transition-duration = 600;
          transition-to-left = true;
          click-to-reveal = true;
        };
        modules = [
          "custom/menu"
          "custom/spacer"
          "tray"
        ];
      };
      "network" = {
        tooltip = true;
        format-wifi = "{icon} ";
        format-icons = [
          "󰤟"
          "󰤢"
          "󰤥"
        ];
        format-ethernet = "󰈀 ";
        tooltip-format = "Network: <big><b>{essid}</b></big> {bandwidthTotalBits}\nSignal strength: <b>{signaldBm}dBm ({signalStrength}%)</b>\nFrequency: <b>{frequency}MHz</b>\nInterface: <b>{ifname}</b>\nIP: <b>{ipaddr}/{cidr}</b>\nGateway: <b>{gwaddr}</b>\nNetmask: <b>{netmask}</b>";
        format-linked = "󰈀 {ifname} (No IP)";
        format-disconnected = " ";
        tooltip-format-disconnected = "Disconnected";
        on-click = "networkmanager_dmenu";
        interval = 2;
      };
      "group/audio" = {
        orientation = "horizontal";
        drawer = {
          transition-duration = 600;
          transition-to-left = true;
          click-to-reveal = true;
        };
        modules = [
          "pulseaudio"
          "pulseaudio/slider"
        ];
      };
      "pulseaudio" = {
        format = "{icon}";
        rotate = 0;
        format-muted = "󰖁";
        tooltip-format = "{icon} {desc} // {volume}%";
        scroll-step = 5;
        format-icons = {
          default = [
            "󰕿"
            "󰖀"
            "󰕾"
          ];
        };
      };
      "pulseaudio/slider" = {
        orientation = "horizontal";
        min = 5;
        max = 100;
        rotate = 0;
        device = "pulseaudio";
        scroll-step = 1;
      };
      "group/backlight" = {
        orientation = "horizontal";
        drawer = {
          transition-duration = 600;
          transition-to-left = true;
          click-to-reveal = true;
        };
        modules = [
          "backlight"
          "backlight/slider"
          "custom/smallspacer"
        ];
      };
      "backlight" = {
        device = "amdgpu_bl1";
        rotate = 0;
        format = "{icon}";
        format-icons = [
          "󰃞"
          "󰃝"
          "󰃟"
          "󰃠"
        ];
        tooltip = true;
        tooltip-format = "{percent}%";
        scroll-step = 1;
        min-length = 2;
      };
      "backlight/slider" = {
        min = 5;
        max = 100;
        rotate = 0;
        device = "amdgpu_bl1";
        scroll-step = 1;
      };
      "memory" = {
        interval = 1;
        rotate = 0;
        format = "{icon}{used:0.1f}{icon}";
        format-icons = [ "▁" "▂" "▃" "▄" "▅" "▆" "▇" "█"];
        states = {
          warning = 70;
          critical = 90;
        };
        tooltip = true;
        tooltip-format = "Used: {used:0.2f} GiB\nTotal: {total} GiB\nSwap: {swapUsed} GiB/{swapTotal} GiB";
      };
      "cpu" = {
        interval = 1;
        rotate = 0;
        format = "{icon}";
        format-icons = [
          "󰋙"
          "󰫃"
          "󰫄"
          "󰫅"
          "󰫆"
          "󰫇"
          "󰫈"
        ];
      };
      "clock" = {
        format = "{:%I:%M %p}";
        rotate = 0;
        tooltip-format = "<tt>{calendar}</tt>";
        calendar = {
          mode = "month";
          mode-mon-col = 3;
          on-scroll = 1;
          on-click = "shift_reset";
          on-click-right = "mode";
          format = 
          let 
            c = config.lib.stylix.colors.withHashtag;
          in {
            months   = "<span color='${c.base07}'><b>{}</b></span>";
            days     = "<span color='${c.base05}'>{}</span>";
            weeks    = "<span color='${c.base03}'><b>W{}</b></span>";
            weekdays = "<span color='${c.base0C}'><b>{}</b></span>";
            today    = "<span color='${c.base00}' bgcolor='${c.base0C}'><b>{}</b></span>";
          };
        };
        actions = {
          on-click-right = "mode";
        };
      };
      "custom/notification" = {};
      "battery" = {
        states = {
          good = 95;
          warning = 30;
          critical = 20;
        };
        format = "{icon}";
        rotate = 0;
        format-plugged = "󰂄";
        format-icons = [
          "󰂎"
          "󰁺"
          "󰁻"
          "󰁼"
          "󰁽"
          "󰁾"
          "󰁿"
          "󰂀"
          "󰂁"
          "󰂂"
          "󰁹"
        ];
        on-click-right = "systemctl --user restart waybar";
      };
    };
    style = ''
      window#waybar { font-size: 15px; }
    '' + builtins.readFile ./style.css;
  };
}
