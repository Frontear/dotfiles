{
  name = "shared/my.persist";

  nodes.machine = { config, lib, ... }: {
    my.defaults.enable = false;

    my.persist = {
      enable = true;

      directories = [{
        path = "/foo";
        unique = false;
      }];

      files = [{
        path = "/bar";
        unique = false;
      }];
    };

    virtualisation = {
      fileSystems = {
        "/" = lib.mkForce {
          device = "tmpfs";
          fsType = "tmpfs";
          options = [ "noatime" "mode=0755" "noswap" "size=256M" ];
        };

        "/nix" = {
          device = "${config.virtualisation.rootDevice}";
          fsType = "ext4";
          options = [ "noatime" ];

          # WARN: FIX THIS!
          #
          # This VM is showing me a serious issue with the persist-copy service.
          # The service is configured with `RequiresMountsFor=${path.src}`, which
          # for something like `/foo`, means that it sets `Requires = nix.mount`.
          # The `nix.mount` service has `Requires = systemd-fsck@<device>.service`,
          # in this case <device> is `/dev/vda`. By this point `systemd-fsck` is
          # no longer running, but the Requires forces it to come online again.
          # Big problem, the fsck service conflicts with all of the shutdown
          # targets, which results in a transaction conflict. Basically, systemd
          # is simultaneously trying to startup systemd-fsck@<device>.service,
          # and also poweroff.target. These are conflicting.
          #
          # Why doesn't this happen on my live system? Well, for some reason,
          # my BTRFS setup doesn't have systemd-fsck as a required service.
          # This is setup in NixOS itself. BTRFS is skipped, but ext4 is not.
          # Since the VM tests use ext4 as the fsType, I run into this issue.
          # That's also why setting `noCheck` is fixing this, but I honestly
          # very much hate this solution.
          #
          # tl;dr find a good solution that doesn't cause a conflict.
          #
          # see: https://github.com/NixOS/nixpkgs/blob/a217ccb8706a7d5bc6915a1e945af3b9d8edde1d/nixos/modules/tasks/filesystems.nix#L258-L280
          noCheck = true;
        };
      };
    };

    home-manager.users.frontear = {
      my.persist = {
        directories = [{
          path = "~/foo";
          unique = true;
        }];

        files = [{
          path = "~/bar";
          unique = true;
        }];
      };
    };
  };

  testScript = ''
    # TODO: can I populate this from the configuration?
    # TODO: should I check `/etc/machine-id`, `/var/log`, and the other defaults?
    toplevel = [
      ("/foo", "/nix/persist/shared/foo"),
      ("/bar", "/nix/persist/shared/bar"),
      ("/home/frontear/foo", "/nix/persist/unique/default/home/frontear/foo"),
      ("/home/frontear/bar", "/nix/persist/unique/default/home/frontear/bar"),
    ]

    machine.start()
    machine.wait_for_unit("default.target")
    machine.wait_for_unit("home-manager-frontear.service")

    with subtest("check filesystems for correct setup"):
      machine.succeed("findmnt -nt tmpfs /")
      machine.succeed("findmnt -nt ext4 /nix")

    with subtest("check systemd services exist"):
      for dst, _ in toplevel:
        machine.succeed(f"systemctl cat persist-remount-$(systemd-escape -p {dst}).service")
        machine.succeed(f"systemctl cat persist-copy-$(systemd-escape -p {dst}).service")

    with subtest("first boot has nothing"):
      machine.fail("test -e /nix/persist")

      for dst, _ in toplevel:
        machine.fail(f"mountpoint -q {dst}")

    with subtest("create files to persist"):
      # TODO: can I read configuration for directories/files here?
      machine.succeed("mkdir -p /foo && echo Hello > /foo/hello.txt")
      machine.succeed("echo Hello > /bar")
      machine.succeed("su -- frontear -c 'mkdir -p ~/foo && echo Hello > ~/foo/hello.txt'")
      machine.succeed("su -- frontear -c 'echo Hello > ~/bar'")

    machine.shutdown()

    machine.start()
    machine.wait_for_unit("default.target")
    machine.wait_for_unit("home-manager-frontear.service")

    with subtest("check persisted paths exist and are mounted"):
      for dst, src in toplevel:
        machine.succeed(f"test -e {src}")
        machine.succeed(f"mountpoint -q {dst}")

    with subtest("check data was copied correctly"):
      # TODO: read from configuration maybe? At least for paths.
      machine.succeed("grep -qx Hello /foo/hello.txt")
      machine.succeed("grep -qx Hello /bar")
      machine.succeed("su -- frontear -c 'grep -qx Hello ~/foo/hello.txt'")
      machine.succeed("su -- frontear -c 'grep -qx Hello ~/bar'")

    # TODO: add permission checks?
  '';
}