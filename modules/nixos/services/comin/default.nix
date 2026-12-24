{ config, inputs, ... }:
let
  repoUrl = "https://github.com/keanuk/nix-config";
in
{
  flake.modules.nixos = {
    # Server role: tracks `main` directly and switches live so the build host
    # (`ursa`) stays self-healing and cannot deadlock on its own CI runner.
    comin = _: {
      imports = [ inputs.comin.nixosModules.comin ];

      nixpkgs.overlays = [ inputs.comin.overlays.default ];

      services.comin = {
        enable = true;
        remotes = [
          {
            name = "origin";
            url = repoUrl;
            branches.main = {
              name = "main";
              operation = "switch";
            };
          }
        ];
      };
    };

    # Desktop/laptop role: tracks `deployed/nixos` (promoted only after `ursa`
    # finishes building and caching closures) and stages updates with
    # `operation = "boot"` so they activate cleanly on next reboot.
    comin-desktop = _: {
      imports = [ inputs.comin.nixosModules.comin ];

      nixpkgs.overlays = [ inputs.comin.overlays.default ];

      services.comin = {
        enable = true;
        buildRetryTimer = 300;
        desktop.enable = true;
        remotes = [
          {
            name = "origin";
            url = repoUrl;
            poller.period = 300;
            branches.main = {
              name = "deployed/nixos";
              operation = "boot";
            };
          }
        ];
      };
    };

    # comin opts itself into server; comin-desktop opts into pc and laptop
    server = config.flake.modules.nixos.comin;
    pc = config.flake.modules.nixos.comin-desktop;
    laptop = config.flake.modules.nixos.comin-desktop;
  };
}
