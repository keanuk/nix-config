# Issue: https://github.com/nix-media-server/nixarr/issues/188
# Description: nixpkgs 26.11 removed `services.autobrr.secretFile` via
#   `lib.mkRemovedOptionModule` (autobrr >= 1.82.0 no longer uses a session
#   secret), while upstream `nixarr/autobrr/default.nix` still sets
#   `services.autobrr.secretFile = "/dev/null"`. Disable nixpkgs' autobrr
#   module and re-import it without its `mkRemovedOptionModule` import,
#   declaring a hidden no-op `services.autobrr.secretFile` option so nixarr's
#   placeholder definition evaluates without failing assertions.
# Status: active
# Last-checked: 2026-11-29
# Removal condition: Remove when nixarr stops setting `services.autobrr.secretFile`.
{ config, ... }:
{
  flake.modules.nixos.nixarr-autobrr-secretfile =
    { modulesPath, ... }:
    {
      disabledModules = [ "services/misc/autobrr.nix" ];

      imports = [
        (
          {
            config,
            pkgs,
            lib,
            ...
          }:
          let
            upstream = import "${modulesPath}/services/misc/autobrr.nix" {
              inherit config pkgs lib;
            };
          in
          (builtins.removeAttrs upstream [ "imports" ])
          // {
            options = lib.recursiveUpdate upstream.options {
              services.autobrr.secretFile = lib.mkOption {
                type = lib.types.anything;
                default = null;
                visible = false;
              };
            };
          }
        )
      ];
    };

  flake.modules.nixos.nixarr = config.flake.modules.nixos.nixarr-autobrr-secretfile;
}
