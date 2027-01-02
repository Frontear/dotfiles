{
  lib,
  ...
}:
{
  config = {
    # `nftables` is the modern replacement for `iptables`.
    networking.nftables.enable = lib.mkDefault true;
  };
}