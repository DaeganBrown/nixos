{ inputs, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/laptop.nix
  ];

  networking.hostName = "ozy-laptop";
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  system.stateVersion = "26.05";

  zramSwap.enable = true;
  zramSwap.memoryPercent = 50;

  # Serve time to the 192.168.50.0/24 bench network
  services.chrony = {
    enable = true;
    extraConfig = ''
      local stratum 10
      allow 192.168.50.0/24
    '';
  };
  networking.firewall = {
    allowedUDPPorts = [ 123 ];
    trustedInterfaces = [ "enp2s0" ];
    interfaces."wlp3s0".allowedUDPPorts = [ 14901 ];
  };
  services.udev.packages = [ pkgs.platformio-core.udev ];

  # Flight controller USB access, for members of dialout
  services.udev.extraRules = ''
    # DFU bootloader mode (STM32)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0664", GROUP="dialout", TAG+="uaccess"

    # DFU bootloader mode (AT32 / Artery MCUs)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="2e3c", ATTRS{idProduct}=="df11", MODE="0664", GROUP="dialout", TAG+="uaccess"

    # Normal runtime mode (STM32 CDC/VCP - covers most FCs)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", MODE="0664", GROUP="dialout", TAG+="uaccess",ENV{ID_MM_DEVICE_IGNORE}="1"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="0483", MODE="0664", GROUP="dialout", TAG+="uaccess",ENV{ID_MM_DEVICE_IGNORE}="1"
  '';

  custom = {
    boot.loader = "systemd-boot";
    theme = "tron-legacy";
    locale.timeZone = "America/Chicago";
    gpu.vendor = [ "amd" ];
    monitors."eDP-1" = {
      width = 1920;
      height = 1200;
      position = "0x0";
    };

    users = {
      ozy = {
        admin = true;
        extraGroups = [
          "networkmanager"
          "video"
          "dialout"
          "docker"
        ];
      };
    };
  };

  # For the VS Code extension and other prebuilt binaries
  custom.nix-ld.enable = true;

  custom.docker.enable = true;
  custom.printing.enable = true;
  custom.steam.enable = true;
  custom.ethernet-mdr = {
    enable = true;
    interface = "enp2s0";
  };

  home-manager.users.ozy = {
    custom = {
      betaflight.enable = true;
      blender.enable = true;
      edgetx.enable = true;
      orca-slicer.enable = true;
      signal.enable = true;
      yazi.enable = true;
      media.ffmpeg = pkgs.ffmpeg-full;
    };

    home.packages = [
      pkgs.android-tools
      pkgs.distrobox
      inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.glab
    ];
    custom.hyprland.wallpaper = ../../wallpaper/tron-red-bike.jpg;

    # Work shell setup
    programs.bash.initExtra = ''
      source ~/projects/llamaworks-docs/scripts/.bash_mdr
      export GITLAB_TOKEN="$(cat ~/.secret/glab-nix)"
    '';
  };
}
