{
  config,
  lib,
  ...
}:
let
  cfg = config.my.defaults;
in {
  options = {
    my.defaults = {
      enable = lib.mkDefaultEnableOption "defaults";
    } // (lib.genAttrs [
      "useBootloader"
      "useFilesystems"
      "useKernel"
    ] (_: lib.mkOption {
      default = cfg.enable;

      type = with lib.types; bool;
    }));
  };
}