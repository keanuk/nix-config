{ config, inputs, ... }:
{
  flake.modules.darwin = {
    # Tracks `deployed/darwin` (promoted after Darwin evaluation passes in CI).
    # macOS has no bootloader generations, so comin activates live.
    comin =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        launcherPath = "/usr/local/libexec/comin-launcher";

        # Minimal C launcher installed once to the internal boot disk so macOS
        # TCC Full Disk Access (needed when /nix is on an external USB volume)
        # stays bound to a stable binary and cdhash across comin updates.
        cominLauncher = pkgs.runCommand "comin-launcher" { } ''
          mkdir -p "$out/bin"
          "${pkgs.stdenv.cc}/bin/cc" -O2 -Wall -Wextra -Werror \
            ${./_comin-launcher.c} -o "$out/bin/comin-launcher"
        '';
      in
      {
        imports = [ inputs.comin.darwinModules.comin ];

        nixpkgs.overlays = [ inputs.comin.overlays.default ];

        services.comin = {
          enable = true;
          buildRetryTimer = 300;
          # Upstream defaults to "users", which does not exist on macOS.
          grpc.unix_socket_group = "admin";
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

        # Install the launcher onto the internal boot disk if absent; leave an
        # existing binary untouched so its ad-hoc cdhash (and TCC grant) never
        # drifts across nixpkgs rebuilds.
        system.activationScripts.preActivation.text = ''
          /usr/bin/install -d -m 0755 -o root -g wheel /usr/local/libexec
          if [ ! -f ${launcherPath} ]; then
            /usr/bin/install -m 0744 -o root -g wheel ${cominLauncher}/bin/comin-launcher ${launcherPath}
          else
            /usr/sbin/chown root:wheel ${launcherPath}
            /bin/chmod 0744 ${launcherPath}
          fi
        '';

        launchd.daemons.comin.serviceConfig = {
          # Spawn comin as a child of the stable internal-disk launcher instead
          # of `exec`ing directly into /nix/store.
          ProgramArguments = lib.mkForce (
            [ launcherPath ] ++ lib.splitString " " config.launchd.daemons.comin.command
          );

          # Determinate Nix manages `nix` outside `nix.enable`, so `comin`'s
          # default `EnvironmentVariables` (which accesses `config.nix.package`)
          # fails evaluation when `nix.enable = false`. Override the whole attrset
          # with Determinate Nix + standard macOS/Homebrew paths.
          EnvironmentVariables = lib.mkForce {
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
      };

    base = config.flake.modules.darwin.comin;
  };
}
