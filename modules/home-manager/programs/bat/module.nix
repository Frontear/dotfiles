{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.bat;
in {
  config = lib.mkMerge [
    { programs.bat.enable = lib.mkDefault true; }

    (lib.mkIf cfg.enable {
      home.shellAliases = {
        cat = lib.getExe cfg.package;
      };

      stylix.targets.bat.enable = config.stylix.enable;
    })
  ];
}