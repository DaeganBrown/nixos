{ config, lib, ... }:
let
  cfg = config.custom.ruview;
  tailscale = lib.getExe config.services.tailscale.package;
in {
  options.custom.ruview = {
    enable = lib.mkEnableOption "the RuView Wi-Fi sensing server";
    espSources = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      example = [ "192.168.1.0/24" ];
      description = "Addresses or subnets allowed to send CSI frames.";
    };
    tailnetName = lib.mkOption {
      type = lib.types.str;
      example = "myserver.tail1234.ts.net";
      description = "This server's full Tailscale name.";
    };
    tokenFile = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/ruview/ruview.env";
      description = "File on the server holding RUVIEW_API_TOKEN=...";
    };
  };

  config = lib.mkIf cfg.enable {
    custom.tailscale.enable = true;

    virtualisation.oci-containers.backend = "podman";

    virtualisation.oci-containers.containers.ruview = {
      # v0.9.6-beta.1
      image = "docker.io/ruvnet/wifi-densepose@sha256:cc6ff031d66c04ea6cd652a629ee8d974bda226215d224117f36f5fc33eefdaa";
      ports = [
        "127.0.0.1:3000:3000"
        "5005:5005/udp"
      ];
      environment = {
        RUST_LOG = "info";
        CSI_SOURCE = "esp32";
        RUVIEW_UDP_ALLOW = lib.concatStringsSep "," cfg.espSources;
        SENSING_ALLOWED_HOSTS = cfg.tailnetName;
        RUVIEW_NO_EDGE_REGISTRY = "true";
      };
      environmentFiles = [ cfg.tokenFile ];
      volumes = [ "ruview-data:/app/data" ];
      extraOptions = [
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges"
        "--memory=1g"
        "--cpus=2"
      ];
    };

    networking.firewall.allowedUDPPorts = [ 5005 ];

    # https://<tailnetName>/ on the tailnet only
    systemd.services.ruview-tailscale-serve = {
      description = "Expose RuView on the tailnet";
      after = [ "tailscaled.service" "network-online.target" ];
      wants = [ "tailscaled.service" "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${tailscale} serve --bg --https=443 http://127.0.0.1:3000";
        ExecStop = "${tailscale} serve --https=443 off";
      };
    };
  };
}
