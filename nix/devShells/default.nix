{
  lib,
  ...
}:
{
  imports = [
    ./per-package.nix
  ];

  perSystem = { self', pkgs, ... }: {
    devShells.default = pkgs.callPackage ./shell.nix {
      scripts =
        self'.packages
        |> lib.attrVals [
          "nix-benchmark"
          "update-dotfiles"
          "nixos-utils"
        ];
    };
  };
}