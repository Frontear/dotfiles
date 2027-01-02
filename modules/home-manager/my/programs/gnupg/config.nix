{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.programs.gnupg;
in {
  config = lib.mkIf cfg.enable {
    my.persist.directories = [
      {
        path = config.programs.gpg.homedir;
        unique = false;
      }
      {
        path = "~/.ssh";
        unique = false;
      }
    ];


    # https://wiki.archlinux.org/title/GnuPG#Configure_pinentry_to_use_the_correct_TTY
    programs.ssh = lib.mkIf (cfg.agent.sshKeys != []) {
      enable = true;

      settings.refresh-tty.header = ''
        Match host * exec "${lib.getExe' cfg.package "gpg-connect-agent"} UPDATESTARTUPTTY /bye"
      '';
    };


    programs.gpg = {
      inherit (cfg)
        enable
        package
        ;

      homedir = "${config.xdg.dataHome}/gnupg";
    };

    services.gpg-agent = {
      inherit (cfg.agent)
        sshKeys
        ;

      enable = true;
      enableSshSupport = lib.mkIf (cfg.agent.sshKeys != []) true;

      pinentry.package = lib.getAttr cfg.pinentryType {
        "dumb" = pkgs.pinentry-tty;
        "gnome" = pkgs.pinentry-gnome3;
      };
    };
  };
}