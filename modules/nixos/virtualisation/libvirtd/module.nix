{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.virtualisation.libvirtd;
in {
  config = lib.mkIf cfg.enable {
    my.persist.directories = [{
      # TOOD: is the entire directory necessary?
      path = "/var/lib/libvirt";
      unique = true;
    }];

    # Allow VMs to redirect USB devices.
    virtualisation.spiceUSBRedirection.enable = true;

    virtualisation.libvirtd = {
      qemu = {
        package = pkgs.qemu_kvm; # NOTE: architecture limitations
        swtpm.enable = true; # Emulate TPM inside of VMs.

        # Enable the ability to share a folder with a guest.
        vhostUserPackages = [
          pkgs.virtiofsd
        ];
      };
    };
  };
}