{
  lib,
  ...
}:
{
  config = lib.mkMerge [
    { programs.fastfetch.enable = lib.mkDefault true; }
  ];
}