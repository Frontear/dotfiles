{
  ...
}:
{
  perSystem = { self', pkgs, ... }: {
    devShells = {
      default = pkgs.callPackage ./default/shell.nix {
        inputsFrom = [
          self'.packages.default
        ];
      };
    };
  };
}