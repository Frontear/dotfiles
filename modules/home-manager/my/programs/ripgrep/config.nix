{
  config,
  lib,
  ...
}:
let
  cfg = config.my.programs.ripgrep;
in {
  config = lib.mkIf cfg.enable {
    my.persist.directories = [{
      path = "~/.cache/ripgrep-all";
      unique = false;
    }];

    home.packages = [
      cfg.package
    ];
  };
}