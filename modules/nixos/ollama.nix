{ config, lib, ... }:
let
  cfg = config.custom.ollama;
in {
  options.custom.ollama = {
    enable = lib.mkEnableOption "the Ollama local model server";
    models = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "glm-ocr" ];
      description = "Models to download once the server is up.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.ollama = {
      enable = true;
      loadModels = cfg.models;
    };
  };
}
