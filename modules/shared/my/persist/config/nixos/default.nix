{
  config,
  lib,
  ...
}:
let
  cfg = config.my.persist;
in {
  imports = [
    ./copy-service.nix
    ./initrd-mount-service.nix
    ./remount-service.nix
  ];

  config = lib.mkIf cfg.enable {
    # Automatically add a default sane set of directories
    # to persist on a standard system.
    my.persist = {
      directories = [
        {
          # contains persistent information about system state for services
          path = "/var/lib";
          unique = true;
        }
        {
          # logging.. fairly straightforward, you'd always want this.
          path = "/var/log";
          unique = true;
        }
        {
          # contrary to the name, it's intended to hold persistent data.
          # see: https://refspecs.linuxfoundation.org/FHS_3.0/fhs/ch05s15.html
          path = "/var/tmp";
          unique = true;
        }
      ];

      files = [
        {
          # systemd uses this to match up system-specific data.
          path = "/etc/machine-id";
          unique = true;
        }
      ];
    };

    # Kill the `systemd-machine-id-commit` service, introduced in systemd 256.7.
    #
    # This service is to ensure `/etc/machine-id` is only created after the
    # first boot is completed. During boot up, systemd writes "uninitialized"
    # to `/etc/machine-id` on the root, which in our case is a `tmpfs`. It then
    # writes a real ID to `/run/machine-id` and bind mounts it over the path
    # `/etc/machine-id`. Once the first boot is fully completed, this service
    # fires and commits the ID to `/etc/machine-id`, removing the bind mount.
    #
    # Originally I had suppressed these units in both the initrd and system,
    # because they conflicted with our bind mount setup. systemd would fire
    # this service because `/etc/machine-id` was a bind-mount to the persist
    # volume, which confused it. By adding `ConditionFirstBoot`, systemd
    # prevents this service from firing, which avoids the issue.
    #
    # Why have this service fire at all? I'd like for systemd to actually
    # commit the file from `/run/machine-id` to the actual `/etc/machine-id`
    # path, which can then be gracefully copied. If it remains a bind mount,
    # then if the bind mount goes down we lose the machine-id.
    systemd.services."systemd-machine-id-commit" = {
      unitConfig = {
        ConditionFirstBoot = true;
      };
    };
  };
}