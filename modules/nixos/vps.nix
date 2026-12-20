_: {
  flake.modules.nixos.vps =
    { lib, pkgs, ... }:
    {
      swapDevices = [
        {
          device = "/var/swapfile";
          size = 2048;
          priority = 0;
        }
      ];

      boot = {
        kernel.sysctl = {
          "vm.swappiness" = 60;
          "vm.vfs_cache_pressure" = 50;
          "vm.dirty_ratio" = 10;
          "vm.dirty_background_ratio" = 5;
        };
      };

      nix = {
        settings = {
          max-jobs = 1;
          cores = 1;
          builders-use-substitutes = true;
          log-lines = 25;
          min-free = 512000000;
          max-free = 1024000000;
        };
        gc = {
          automatic = lib.mkForce true;
          dates = lib.mkForce "daily";
          options = lib.mkForce "--delete-older-than 3d";
        };
      };

      # Public VPSes do not need any secrets from the shared secrets.yaml
      # (SSH is key-only and sudo is passwordless), so keep them out of
      # .sops.yaml and skip sops secret installation completely.
      sops.secrets = lib.mkForce { };

      security = {
        # Required by deploy-rs (sshUser = "keanu" / "nix-deploy", user = "root")
        # for non-interactive activation. Per-site CI keys must use the
        # unprivileged staticWebsite.deployUser ("deploy"), never keanu or nix-deploy.
        sudo-rs.wheelNeedsPassword = false;
      };

      # Dedicated automated deploy-rs user used by the self-hosted runner on
      # ursa. Kept separate from both `keanu` (human admin) and `deploy`
      # (unprivileged staticWebsite sync user) so the VPS deploy key only grants
      # access to VPS hosts and can be rotated/revoked independently.
      users.users.nix-deploy = {
        isNormalUser = true;
        description = "Automated deploy-rs user for ursa CI";
        shell = pkgs.bashInteractive;
        extraGroups = [ "wheel" ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDUxU691U59tsl9JX4PNY6GbTJPXI3c9hnggfj6Tr/ls ursa-vps-deploy"
        ];
      };

      systemd = {
        oomd = {
          enable = true;
          enableRootSlice = true;
          enableUserSlices = true;
        };
      };

      # NOTE: journald limits live in journald.conf, not the unit's
      # serviceConfig (keys there are silently ignored).
      services.journald.settings.Journal = {
        SystemMaxUse = "100M";
        RuntimeMaxUse = "50M";
      };

      networking = {
        useDHCP = lib.mkDefault true;
      };

      time.timeZone = "UTC";

      i18n = {
        defaultLocale = lib.mkForce "en_US.UTF-8";
        extraLocales = lib.mkForce [ ];
        extraLocaleSettings = lib.mkForce {
          LC_ALL = "en_US.UTF-8";
        };
      };
    };
}
