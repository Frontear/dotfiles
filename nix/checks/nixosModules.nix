{
  inputs,
  self,
  ...
}:
let
  inherit (self) lib;

  nixos = import "${inputs.nixpkgs}/nixos/lib" {
    inherit lib;
  };

  # Mostly copied from Nixpkgs.
  #
  # see: https://github.com/NixOS/nixpkgs/blob/3b75a5418b336401942dd1551a02d161cd1b9a56/pkgs/build-support/testers/default.nix#L194-L210
  runNixOSTest = testModule: pkgs:
    nixos.runTest {
      imports = [
        testModule
      ];

      # Applies to both `containers` and `nodes`, but I will probably
      # only be using `nodes`.
      defaults = { ... }: {
        imports = [
          self.nixosModules.default
        ];

        config = {
          # The default boot loader module sets up Lanzaboote.
          # That makes zero sense in a VM.
          my.defaults = {
            useBootloader = false;
          };
        };
      };

      hostPkgs = pkgs;
    };
in {
  perSystem = { pkgs, ... }: {
    # VM tests only run on a Linux host.
    # Darwin support is coming, but honestly I don't really care
    # about that anyways. Nonetheless, we offer this check.
    checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      nixosModules = let
        tests = lib.filesystem.listFilesRecursive ../../modules
        # TODO: better discovery mechanism?
        # TODO: move to `lib`?
        |> lib.filter (x: baseNameOf x == "test.nix")
        |> lib.map (testModule: {
          # TODO: costly import just to access one attribute.
          name = (import testModule).name;
          value = runNixOSTest testModule pkgs;
        })
        |> lib.listToAttrs;
      in (pkgs.linkFarm "all-nixosModules" tests).overrideAttrs (_: {
        passthru = {
          # Access `driverInteractive` from here.
          #
          # e.g. `nix run '.#checks.x86_64-linux.nixosModules.tests."shared/my.persist".driverInteractive'`
          inherit tests;
        };
      });
    };
  };
}