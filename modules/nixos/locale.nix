{ config, lib, ... }:
let
  cfg = config.custom.locale;
  locale = "en_US.UTF-8";
in {
  options.custom.locale = {
    enable = lib.mkEnableOption "time zone, locale and keyboard";

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "America/New_York";
      example = "America/Chicago";
      description = "IANA time zone name.";
    };
  };

  config = lib.mkIf cfg.enable {
    time.timeZone = cfg.timeZone;

    i18n.defaultLocale = locale;
    i18n.extraLocaleSettings = {
      LC_ADDRESS = locale;
      LC_IDENTIFICATION = locale;
      LC_MEASUREMENT = locale;
      LC_MONETARY = locale;
      LC_NAME = locale;
      LC_NUMERIC = locale;
      LC_PAPER = locale;
      LC_TELEPHONE = locale;
      LC_TIME = locale;
    };

    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };
  };
}
