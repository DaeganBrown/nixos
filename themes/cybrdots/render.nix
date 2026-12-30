# Swaps the colors and font written into the upstream files for the chosen ones
{ lib, cfg }:
let
  original = import ./palette.nix;
  marked = [ "err0" "err1" "ok0" "ok1" ];
  names = lib.subtractLists (marked ++ [ "accent256" ]) (lib.attrNames original);

  from =
    lib.concatMap (n: [ "#${original.${n}}" "#${lib.toLower original.${n}}" ]) names
    ++ map (n: "@${n}@") marked
    ++ [ "GeistMono Nerd Font" ];
  to =
    lib.concatMap (n: [ "#${cfg.palette.${n}}" "#${cfg.palette.${n}}" ]) names
    ++ map (n: cfg.palette.${n}) marked
    ++ [ cfg.font.name ];

  text = lib.replaceStrings from to;
  file = path: text (builtins.readFile path);
in {
  inherit text file;

  # A copy of a folder with every file rendered
  dir = pkgs: name: path:
    pkgs.linkFarm name (map (source:
      let relative = lib.removePrefix "${toString path}/" (toString source);
      in {
        name = relative;
        path = pkgs.writeText (baseNameOf relative) (file source);
      }) (lib.filesystem.listFilesRecursive path));
}
