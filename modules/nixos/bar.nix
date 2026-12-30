{ lib, ... }: {
  # A fact about the machine, which every theme's bar follows
  options.custom.bar.position = lib.mkOption {
    type = lib.types.enum [ "top" "bottom" ];
    default = "top";
    description = "Screen edge the bar sits on.";
  };
}
