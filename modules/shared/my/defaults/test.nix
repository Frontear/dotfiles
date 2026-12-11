{
  name = "shared/my.defaults";

  nodes.machine = { config, pkgs, ... }: {
    # Disable Disko from modifying configuration options, like
    # `config.fileSystems`.
    disko.enableConfig = false;
    disko.devices = {
      disk.main = {
        device = "/dev/loop0";

        # Provide a generic password so the LUKS volume can be encrypted.
        content.partitions.nix.content.settings.keyFile = pkgs.writeText "luks-password" ''
          hunter2
        '';
      };
    };

    # Disko script that destroys, formats, and mounts..
    # We use this to check the partition layout.
    environment.systemPackages = [
      pkgs.cryptsetup
      config.system.build.destroyFormatMount
    ];
  };

  testScript = ''
    diskSizeGB = 3

    machine.start()
    machine.wait_for_unit("default.target")

    with subtest("create the loop device at /dev/loop0"):
      machine.succeed(f"truncate -s {diskSizeGB}G /dev-loop0.img")
      machine.succeed("losetup /dev/loop0 /dev-loop0.img")

    with subtest("run disko script on /dev/loop0"):
      machine.succeed("disko-destroy-format-mount --yes-wipe-all-disks")

    with subtest("check partition labels"):
      machine.succeed("test -b /dev/disk/by-partlabel/boot")
      machine.succeed("test -b /dev/disk/by-partlabel/nix")

    with subtest("check partition sizes"):
      machine.succeed("lsblk -no SIZE /dev/disk/by-partlabel/boot | grep -qw '1G'")
      machine.succeed(f"lsblk -no SIZE /dev/disk/by-partlabel/nix | grep -qw '{diskSizeGB - 1}G'")

    with subtest("check partition types"):
      machine.succeed("lsblk -no PARTTYPENAME /dev/disk/by-partlabel/boot | grep -qx 'EFI System'")
      machine.succeed("lsblk -no PARTTYPENAME /dev/disk/by-partlabel/nix | grep -qx 'Linux filesystem'")

    with subtest("check /nix is LUKS"):
      machine.succeed("cryptsetup isLuks /dev/disk/by-partlabel/nix")
      machine.succeed("findmnt -no SOURCE /mnt/nix | grep -qx '/dev/mapper/crypted'")

    with subtest("check filesystem types"):
      machine.succeed("findmnt -nt tmpfs /mnt")
      machine.succeed("findmnt -nt vfat /mnt/boot")
      machine.succeed("findmnt -nt btrfs /mnt/nix")

    with subtest("check mount options"):
      # `findmnt` treats 'no' as an inversion on the list, so 'noatime' means
      # "check for the lack of atime". Adding a '+' fixes it, so it properly
      # checks for 'noatime'.
      machine.succeed("findmnt -nO '+noatime,size=${toString (256 * 1024)}k,mode=755,+noswap' /mnt")
      machine.succeed("findmnt -nO '+noatime,fmask=0077,dmask=0077' /mnt/boot")
      machine.succeed("findmnt -nO '+noatime,compress=zstd:3' /mnt/nix")
  '';
}