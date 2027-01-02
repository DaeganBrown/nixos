{ config, lib, ... }:
let
  cfg = config.custom.graphics;
in {
  options.custom.graphics.enable = lib.mkEnableOption "GPU acceleration";

  options.custom.gpu.vendor = lib.mkOption {
    type = lib.types.listOf (lib.types.enum [ "amd" "nvidia" ]);
    default = [ ];
    description = "GPU makers in this machine.";
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
    }

    (lib.mkIf (lib.elem "amd" config.custom.gpu.vendor) {
      hardware.amdgpu.initrd.enable = lib.mkDefault true;
    })

    (lib.mkIf (lib.elem "nvidia" config.custom.gpu.vendor) {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia = {
        modesetting.enable = true;
        # Cards older than Turing (GTX 16 / RTX 20) need false
        open = lib.mkDefault true;
        # Keeps video memory across suspend. The open driver manages without
        powerManagement.enable = lib.mkDefault (!config.hardware.nvidia.open);
      };
    })
  ]);
}
