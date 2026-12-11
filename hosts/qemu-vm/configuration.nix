{
  ...
}:
{
  config = {
    my.defaults = {
      # Lanzaboote is too tedious to setup here.
      useBootloader = false;

      # LUKS encryption is too tedious to setup here.
      useFilesystems = false;
    };

    my.desktops.gnome.enable = true;
    my.persist.enable = true;

    boot.loader.efi.canTouchEfiVariables = true;
    boot.loader.systemd-boot.enable = true;

    fileSystems = {
      "/" = {
        device = "tmpfs";
        fsType = "tmpfs";
        options = [ "noatime" "mode=0755" "noswap" "size=256M" ];
      };

      "/boot" = {
        device = "/dev/disk/by-partlabel/boot";
        fsType = "vfat";
        options = [ "noatime" "fmask=0022" "dmask=0022" ];
      };

      "/nix" = {
        device = "/dev/disk/by-partlabel/nix";
        fsType = "ext4";
        options = [ "noatime" ];

        noCheck = true;
      };

      "/vm-shared" = {
        device = "share";
        fsType = "virtiofs";
        options = [ "noatime" ];
      };
    };

    services = {
      qemuGuest.enable = true;
      spice-vdagentd.enable = true;
    };
  };
}