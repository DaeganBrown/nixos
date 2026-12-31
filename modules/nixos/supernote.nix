{ config, lib, ... }:
let
  cfg = config.custom.supernote;
in {
  options.custom.supernote.enable = lib.mkEnableOption "Supernote sync";

  config = lib.mkIf cfg.enable {
    # USB access to the device goes through gvfs
    services.gvfs.enable = true;
  };
}
