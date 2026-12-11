{
  nixosConfig,
  lib,
  ...
}:
{
  options = {
    my.programs.virt-manager = {
      enable = lib.mkEnableOption "virt-manager" // {
        default = nixosConfig.programs.virt-manager.enable;

        readOnly = true;
      };
    };
  };
}