{ inputs, ... }:
let
  sharedHmSettings = {
    useUserPackages = true;
    useGlobalPkgs = true;
    backupCommand = "mv \"$1\" \"$1.backup.$(date +%Y%m%d-%H%M%S).$$\"";
    extraSpecialArgs = { inherit inputs; };
  };
in
{
  flake.modules = {
    nixos = {
      home-manager = {
        imports = [ inputs.home-manager.nixosModules.home-manager ];
        home-manager = sharedHmSettings;
      };

      home-manager-stable = {
        imports = [ inputs.home-manager-stable.nixosModules.home-manager ];
        home-manager = sharedHmSettings;
        nix.registry.home-manager.flake = inputs.home-manager-stable;
      };
    };

    darwin.home-manager = {
      imports = [ inputs.home-manager.darwinModules.home-manager ];
      home-manager = sharedHmSettings;
    };
  };
}
