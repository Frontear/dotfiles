{
  lib,
  ...
}:
{
  imports = [
    ./nixosConfigurations.nix
    ./nixosModules.nix
    ./templates.nix
  ];

  perSystem = { self', pkgs, ... }: {
    checks = {
      devShells = (pkgs.linkFarm "all-devShells" (
        self'.devShells
        |> lib.mapAttrsToList (name: value: {
          inherit name;
          path = value;
        })
      ));

      packages = (pkgs.linkFarm "all-packages" (
        self'.packages
        |> lib.mapAttrsToList (name: value: {
          inherit name;
          path = value;
        })
      ));
    };
  };
}