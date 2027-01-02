{
  ...
}:
{
  perSystem = { self', pkgs, ... }: {
    packages = {
      default = self'.packages.app;

      app = pkgs.callPackage ./app/package.nix {};
    };
  };
}