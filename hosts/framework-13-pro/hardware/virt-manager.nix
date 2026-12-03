{
  lib,
  ...
}:
{
  config = {
    programs.virt-manager.enable = true;

    # Enable VFIO modules to passthrough the Intel VFs.
    boot.initrd.kernelModules =  lib.mkBefore [
      "vfio_pci"
      "vfio"
      "vfio_iommu_type1"
    ];

    # Enable IOMMU for PCI passthrough support.
    boot.kernelParams = [
      "intel_iommu=on"
      "iommu=pt"
    ];

    # Disable autoprobe so the `xe` driver doesn't bind to the VFs, then
    # create the VFs. This prevents the host system from connecting to them,
    # which is important because if they do connect, then moving them to/from
    # a VM will cause the graphical session to crash.
    #
    # see: https://github.com/Frontear/dotfiles/issues/84
    services.udev.extraRules = let
      numVFs = 1;
    in ''
      ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:02.0", DRIVER=="xe", ATTR{sriov_drivers_autoprobe}="0", ATTR{sriov_numvfs}="${toString numVFs}"
    '';
  };
}