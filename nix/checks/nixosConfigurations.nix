{
  self,
  lib,
  ...
}:
let
  mkNixosConfigurationCheck = pkgs: name: value: let
    config = value.config;
    build = config.system.build;
  in pkgs.linkFarm "${name}-checks" ({
    toplevel = build.toplevel;
  } // lib.optionalAttrs (build ? isoImage) {
    # Only hosts that import the ISO modules have this derivation.
    isoImage = build.isoImage;
  } // lib.optionalAttrs (config.disko.devices.disk != {}) {
    # Test if Disko can still understand the module definitions and
    # produce a script that destroy, format, and mounts the disk layout.
    diskoScript = build.diskoScript;
  });
in {
  perSystem = { pkgs, ... }: {
    checks = {
      nixosConfigurations = pkgs.linkFarm "all-nixosConfigurations" (
        self.nixosConfigurations
        |> lib.filterAttrs (_: value:
          value.pkgs.stdenv.hostPlatform == pkgs.stdenv.hostPlatform
        )
        |> lib.mapAttrsToList (name: value: {
          inherit name;
          path = mkNixosConfigurationCheck pkgs name value;
        })
      );
    };
  };
}