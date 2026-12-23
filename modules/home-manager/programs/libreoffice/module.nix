{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.libreoffice;
in {
  config = lib.mkIf cfg.enable {
    my.persist.directories = [{
      path = "~/.config/libreoffice";
      unique = true;
    }];

    fonts.fontconfig.enable = lib.mkDefault true;

    home.packages = with pkgs; [
      # Microsoft fonts
      corefonts
      vista-fonts

      (hunspell.withDicts (dict: [
        dict.en_CA
        dict.en_US
      ]))
    ];
  };
}