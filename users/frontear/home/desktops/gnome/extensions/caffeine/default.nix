{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.desktops.gnome;

  # Apps that activate Caffeine
  parsec = config.my.programs.parsec.enable;
  virt-manager = config.my.programs.virt-manager.enable;
in {
  config = lib.mkIf cfg.enable {
    my.desktops.gnome.extensions = with pkgs.gnomeExtensions; [
      caffeine
    ];

    dconf = {
      settings = {
        "org/gnome/shell/extensions/caffeine" = {
          enable-fullscreen = true;

          # Keep caffeine as transparent as possible.
          # Either an app is full-screen, or is declared
          # to inhibit. No manual toggling. Mainly because I hate
          # how it looks in the Quick Settings menu. Wish I could change that.
          show-toggle = false;
          show-notifications = false;

          # TODO: populate with apps.
          inhibit-apps = []
          ++ lib.optional parsec "parsecd.desktop"
          ++ lib.optional virt-manager "virt-manager.desktop";
        };
      };
    };
  };
}