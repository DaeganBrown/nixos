{ config, lib, ... }:
let
  cfg = config.custom.scrub;
  btrfs = lib.filter (fs: fs.fsType == "btrfs") (lib.attrValues config.fileSystems);

  # Subvolumes share a device, and one scrub covers them all
  mountPoints = lib.attrValues
    (lib.listToAttrs (map (fs: lib.nameValuePair fs.device fs.mountPoint) btrfs));
in {
  options.custom.scrub.enable = lib.mkEnableOption "monthly scrubs of btrfs disks";

  config = lib.mkIf cfg.enable {
    services.btrfs.autoScrub = lib.mkIf (btrfs != [ ]) {
      enable = true;
      interval = "monthly";
      fileSystems = mountPoints;
    };
  };
}
