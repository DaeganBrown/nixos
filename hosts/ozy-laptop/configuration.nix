{ config, pkgs, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix 
      ../../modules/nixos/multi-media.nix 
      ../../modules/nixos/fonts.nix
      ../../modules/nixos/steam.nix
      ../../modules/nixos/radeon.nix
      ../../modules/nixos/discord.nix
      ../../modules/nixos/super-user-rules.nix
      ../../modules/nixos/obsidian.nix
      ../../modules/nixos/ozy/vscode.nix
      ../../modules/nixos/printer.nix
      ../../modules/nixos/betaflight.nix
      ../../modules/nixos/xbox-app.nix
      ../../modules/nixos/tuigreet.nix
      ../../modules/nixos/tailscale.nix
      ../../modules/nixos/collections/game-dev.nix
      # ../../modules/nixos/fingerprint-scanner.nix

      # MDR stuff
      ../../modules/nixos/ozy/netplans.nix
      ../../modules/nixos/uah-vpn.nix
    ];
  programs.bash.interactiveShellInit = ''
    source ~/projects/llamaworks-docs/scripts/.bash_mdr
  '';
  services.chrony = {
  enable = true;
  extraConfig = ''
    local stratum 10
    allow 192.168.50.0/24
  '';
};
  networking.firewall.interfaces."wlp3s0".allowedUDPPorts = [ 14901 ];
  services.udev.packages = with pkgs; [ platformio-core.udev ];
  networking.firewall.allowedUDPPorts = [ 123 ];
  networking.firewall.trustedInterfaces = [ "enp2s0" ];
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  virtualisation.docker.enable = true;
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  services.displayManager.sddm.enable = false;
  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  networking.hostName = "${config.hostName}"; # Define your hostname.
  networking.networkmanager.enable = true;

  time.timeZone = "America/Chicago";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };
  
  # hardware
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # hyprland
  programs.hyprland.enable = true;
  programs.hyprland.package = inputs.hyprland.packages."${pkgs.stdenv.hostPlatform.system}".hyprland;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Sounds
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."${config.username}" = {
    isNormalUser = true;
    description = "${config.username}";
    extraGroups = [ "networkmanager" "wheel" "dialout" "docker" ];
    packages = with pkgs; [];
  };
  nix.settings.trusted-users = [ "root" "${config.username}" ];
  
  # home manager 
  home-manager = {
    backupFileExtension = "backup";
    extraSpecialArgs = { inherit inputs; };
    users = {
      "${config.username}" = import ./home.nix;
    };
    sharedModules = [
      inputs.stylix.homeModules.stylix
      inputs.zen-browser.homeModules.beta
    ];
  };
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    libnotify
    awww
    android-tools
    python3
    distrobox
    ffmpeg-full
  ];
  
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
  zramSwap.enable = true;
  zramSwap.memoryPercent = 50;

  system.stateVersion = "25.11"; # Did you read the comment?

}
