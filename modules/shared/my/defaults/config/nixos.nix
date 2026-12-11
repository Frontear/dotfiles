{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.defaults;

  usingFacter = config.hardware.facter.reportPath != null;
  singleDisk = lib.length config.hardware.facter.report.hardware.disk == 1;
  mainDisk =
    config.hardware.facter.report.hardware.disk
    |> lib.head
    |> lib.getAttr "unix_device_names"
    # TODO: this skips all of the `/dev/disk/by-id` values.
    # Is this something to be worried about? `/dev/nvme0n1` (example)
    # isn't a stable value, so is using the `by-id` ones better?
    |> lib.filter (x: !lib.hasPrefix "/dev/disk" x)
    |> lib.head;
in {
  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      # Default keymap, locale, and time zone
      console.keyMap = "us";
      i18n.defaultLocale = "en_CA.UTF-8";
      time.timeZone = "America/Toronto";
    }

    (lib.mkIf cfg.useBootloader {
      # NixOS is the governing OS on the EFI partition, and Lanzaboote
      # is used for secure boot setup.
      boot.loader.efi.canTouchEfiVariables = true;
      boot.lanzaboote.enable = true;
    })

    (lib.mkIf cfg.useFilesystems {
      # The filesystem setup that is expected when you follow the README
      my.persist.enable = true;

      disko.devices = {
        nodev = {
          "/" = {
            fsType = "tmpfs";
            mountOptions = [ "noatime" "mode=0755" "noswap" "size=256M" ];
          };
        };

        disk.main = {
          type = "disk";
          device = lib.mkIf (usingFacter && singleDisk) mainDisk;

          content = {
            type = "gpt";

            partitions = {
              boot = {
                type = "EF00";
                size = "1G";
                label = "boot";

                content = {
                  type = "filesystem";
                  format = "vfat";
                  extraArgs = [ "-F" "32" ];

                  mountpoint = "/boot";
                  mountOptions = [ "noatime" "fmask=0077" "dmask=0077" ];
                };
              };

              nix = {
                type = "8300";
                size = "100%";
                label = "nix";

                content = {
                  type = "luks";
                  name = "crypted";

                  content = {
                    type = "filesystem";
                    format = "btrfs";
                    extraArgs = [ "-n" "64k" ];

                    mountpoint = "/nix";
                    mountOptions = [ "noatime" "compress=zstd:3" ];
                  };
                };
              };
            };
          };
        };
      };

      # Since `/nix` is formatted as BTRFS.
      services.btrfs.autoScrub = {
        enable = true;

        fileSystems = [
          "/nix"
        ];

        interval = "weekly";
      };
    })

    (lib.mkIf cfg.useKernel {
      # XanMod kernel has Clear Linux patches
      boot.kernelPackages = pkgs.linuxPackages_xanmod_latest;
    })
  ]);
}