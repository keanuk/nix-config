{ config, ... }:
let
  inherit (config.nixpkgs) baseConfig baseOverlays;
in
{
  flake.modules.darwin.base = _: {
    # Disabled for Determinate Nix
    nix.enable = false;

    nixpkgs = {
      overlays = baseOverlays;
      config = baseConfig;
    };
  };
}
