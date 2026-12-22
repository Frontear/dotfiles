{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.desktops.gnome;
in {
  config = lib.mkIf cfg.enable {
    my.desktops.gnome.extensions = with pkgs.gnomeExtensions; [
      # Needed this override to get the new "show-panel-icon" setting,
      # since I wanted to disable the icon from the shell panel.
      #
      # TODO: drop when Nixpkgs updates
      (gnome-clipboard.override {
        version = "31";
        sha256 = "sha256-1uXlrpGT95oesO+Ayxp4y8x+Ilg2xg4wab890goAVbs=";
      })
    ];

    my.persist.directories = [{
      path = "~/.local/share/gnome-clipboard@b00f.github.io";
      unique = true;
    }];

    dconf = {
      settings = {
        # Disable the GNOME keybinding that uses `Super + V`, so we can rebind
        # it to the clipboard menu.
        "org/gnome/shell/keybindings".toggle-message-tray = [];
        "org/gnome/shell/extensions/gnome-clipboard".shortcut-menu = ["<Super>V"];

        "org/gnome/shell/extensions/gnome-clipboard" = {
          # Hide from shell panel.
          show-panel-icon = false;
        };
      };
    };
  };
}