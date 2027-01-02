{
  config,
  lib,
  ...
}:
let
  cfg = config.my.desktops.gnome;
in {
  imports = [
    ./extensions
    ./stylix
  ];

  config = lib.mkIf cfg.enable {
    my.programs = {
      gnupg.pinentryType = "gnome";

      legcord.enable = true;
      microsoft-edge.enable = true;
      parsec.enable = true;
    };

    programs = {
      libreoffice.enable = true;
      obs-studio.enable = true;
    };

    dconf = {
      settings = {
        # Disable the donation notification popup.
        "org/gnome/settings-daemon/plugins/housekeeping" = {
          donation-reminder-enabled = false;
        };

        # Automatic brightness change causes flickering
        "org/gnome/settings-daemon/plugins/power" = {
          ambient-enabled = false;
        };

        "org/gnome/desktop/interface" = {
          # Show weekday on top bar
          clock-show-weekday = true;

          # Disable activity overview on touching the top-left corner
          enable-hot-corners = false;
        };

        # Allow GNOME to get my location
        "org/gnome/system/location" = {
          enabled = true;
        };

        "org/gnome/shell/app-switcher" = {
          # Alt+Tab will only switch apps within the same workspace, and
          # won't fling me into different workspaces, which is super unnatural.
          current-workspace-only = true;
        };

        # Grab my location automatically for weather
        "org/gnome/shell/weather" = {
          automatic-location = true;
        };

        # Configuring the night light
        "org/gnome/settings-daemon/plugins/color" = {
          night-light-enabled = true;
          night-light-temperature = lib.gvariant.mkUint32 3200;

          # Requires location information to get sunrise/sunset timings
          night-light-schedule-automatic = true;
        };

        "org/gnome/settings-daemon/plugins/media-keys" = {
          custom-keybindings = [
            "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
          ];

          # Disable this shortcut (was Super + F1)
          help = [];
        };

        # New shortcut to open the terminal with Super + Return
        "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
          binding = "<Super>Return";
          command = "kgx";
          name = "Open Console";
        };

        # `switch-applications` doesn't let me switch between windows of the
        # same app, so if I had two console windows, I couldn't Alt + Tab
        # between them. Setting `switch-windows` makes that happen. It's also
        # what windows does by default, which is what I'm used to.
        "org/gnome/desktop/wm/keybindings" = {
          switch-applications = [];
          switch-applications-backward = [];

          switch-windows = [ "<Alt>Tab" ];
          switch-windows-backward = [ "<Shift><Alt>Tab" ];
        };

        "org/gnome/shell" = {
          # Only show these apps on the dock
          favorite-apps = [
            "microsoft-edge.desktop"
            "org.gnome.Nautilus.desktop"
          ];
        };
      };
    };

    # The order here is very Windows-inspired.
    gtk.gtk3.bookmarks = [
      "file://${config.home.homeDirectory}/Desktop"
      "file://${config.home.homeDirectory}/Downloads"
      "file://${config.home.homeDirectory}/Documents"
      "file://${config.home.homeDirectory}/Pictures"
      "file://${config.home.homeDirectory}/Music"
      "file://${config.home.homeDirectory}/Videos"
    ];
  };
}