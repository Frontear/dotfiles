{
  self,
  inputs,
  ...
}:
let
  inherit (inputs)
    disko
    home-manager
    lanzaboote
    nix-index-database
    stylix
    ;

  inherit (self) lib;
in {
  flake = {
    nixosModules.default = {
      imports = [
        (lib.mkModules ../../modules {
          inherit inputs;
        })

        disko.nixosModules.default
        home-manager.nixosModules.default
        lanzaboote.nixosModules.default

        ../../users
      ];

      config = {
        nixpkgs.overlays = [
          self.overlays.default
        ];

        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;

          sharedModules = [
            stylix.homeModules.stylix
            nix-index-database.homeModules.default

            {
              config.stylix.autoEnable = false;
            }
          ];
        };
      };
    };
  };
}