{ config, inputs, ... }:
{
  flake.modules.darwin = {
    # Tracks `deployed/darwin` (promoted after Darwin evaluation passes in CI).
    # macOS has no bootloader generations, so comin activates live.
    comin =
      { lib, pkgs, ... }:
      {
        imports = [ inputs.comin.darwinModules.comin ];

        services.comin = {
          enable = true;
          buildRetryTimer = 300;
          remotes = [
            {
              name = "origin";
              url = "https://github.com/keanuk/nix-config";
              poller.period = 300;
              branches.main = {
                name = "deployed/darwin";
                operation = "switch";
              };
            }
          ];
        };

        # Determinate Nix manages `nix` outside `nix.enable`, so `comin`'s
        # default `EnvironmentVariables` (which accesses `config.nix.package`)
        # fails evaluation when `nix.enable = false`. Override the whole attrset
        # with Determinate Nix + standard macOS/Homebrew paths.
        launchd.daemons.comin.serviceConfig.EnvironmentVariables = lib.mkForce {
          PATH = lib.concatStringsSep ":" [
            "/nix/var/nix/profiles/default/bin"
            (lib.makeBinPath [
              pkgs.git
              pkgs.openssh
            ])
            "/opt/homebrew/bin"
            "/usr/local/bin"
            "/usr/bin"
            "/bin"
            "/usr/sbin"
            "/sbin"
          ];
        };
      };

    base = config.flake.modules.darwin.comin;
  };
}
