{ pkgs, ...}:

{
  stylix.targets.console.enable = true;
  services.greetd = {
    enable = true;
    settings = {
      default_session.command = ''
        ${pkgs.greetd.tuigreet}/bin/tuigreet \
        --time \
        --asterisks \
        --theme 'container=black;border=cyan;title=lightwhite;greet=blue;text=white;time=cyan;prompt=cyan;input=lightwhite;action=lightblack;button=red' \
        --cmd start-hyprland
      '';
    };
  };
  systemd.services.greetd.serviceConfig = {
    Type = "idle";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal";
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };
  environment.etc."greetd/environments".text = ''
    hyprland
  '';
}
