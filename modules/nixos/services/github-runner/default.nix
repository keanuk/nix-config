{
  flake.modules.nixos.github-runner =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.services.nix-config.github-runner;
      runnerDir = "/var/lib/github-runner/nix-config";
    in
    {
      options.services.nix-config.github-runner = {
        enable = lib.mkEnableOption "GitHub Actions self-hosted runner for nix-config CI builds";

        url = lib.mkOption {
          type = lib.types.str;
          default = "https://github.com/keanuk/nix-config";
          description = "GitHub repository URL for the runner.";
        };

        tokenFile = lib.mkOption {
          type = lib.types.path;
          description = ''
            Path to a file containing a GitHub personal access token (classic)
            with 'repo' scope. The module uses this PAT to fetch a short-lived
            runner registration token from the GitHub API on every service start.
          '';
        };

        labels = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "self-hosted"
            "nixos"
            "x86_64-linux"
          ];
          description = "Extra labels to assign to this runner.";
        };

        vpsDeployKeyFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Optional path to an SSH private key used by CI workflows to run deploy-rs against VPS hosts.";
        };
      };

      config = lib.mkIf cfg.enable {
        nix.settings.trusted-users = [ "github-runner" ];

        environment.systemPackages = [ pkgs.cachix ];

        nixpkgs.config.permittedInsecurePackages = [
          "nodejs-20.20.2"
          "nodejs-slim-20.20.2"
        ];

        users.users.github-runner = {
          isSystemUser = true;
          group = "github-runner";
          home = runnerDir;
          createHome = true;
          description = "GitHub Actions runner user";
        };

        users.groups.github-runner = { };

        systemd.services.github-runner-nix-config = {
          description = "GitHub Actions self-hosted runner for nix-config";
          wantedBy = [ "multi-user.target" ];
          after = [ "network-online.target" ];
          requires = [ "network-online.target" ];

          environment = lib.optionalAttrs (cfg.vpsDeployKeyFile != null) {
            VPS_DEPLOY_KEY_FILE = toString cfg.vpsDeployKeyFile;
          };

          serviceConfig = {
            Type = "simple";
            User = "github-runner";
            Group = "github-runner";
            WorkingDirectory = runnerDir;
            ExecStartPre = pkgs.writeShellScript "github-runner-config" ''
              set -uo pipefail
              export HOME=${runnerDir}

              # If already configured, nothing to do.
              if [ -f ${runnerDir}/.runner ]; then
                echo "Runner already configured, skipping registration."
                exit 0
              fi

              echo "Fetching runner registration token from GitHub API..."

              PAT=$(${pkgs.coreutils}/bin/cat "${cfg.tokenFile}")
              API_URL="https://api.github.com/repos/${lib.removeSuffix "/" (lib.removePrefix "https://github.com/" cfg.url)}/actions/runners/registration-token"

              # Fetch a fresh registration token (expires in 1 hour)
              RESPONSE=$(${pkgs.curl}/bin/curl -sS -w "\n%{http_code}" -X POST \
                -H "Authorization: token $PAT" \
                -H "Accept: application/vnd.github.v3+json" \
                "$API_URL")

              HTTP_CODE=$(${pkgs.coreutils}/bin/echo "$RESPONSE" | ${pkgs.coreutils}/bin/tail -n 1)
              BODY=$(${pkgs.coreutils}/bin/echo "$RESPONSE" | ${pkgs.coreutils}/bin/head -n -1)

              if [ "$HTTP_CODE" != "201" ]; then
                echo "Failed to fetch registration token (HTTP $HTTP_CODE):"
                echo "$BODY"
                echo "Warning: runner registration skipped."
                exit 0
              fi

              REG_TOKEN=$(${pkgs.coreutils}/bin/echo "$BODY" | ${pkgs.jq}/bin/jq -r '.token')
              if [ "$REG_TOKEN" = "null" ] || [ -z "$REG_TOKEN" ]; then
                echo "Failed to extract registration token from API response:"
                echo "$BODY"
                echo "Warning: runner registration skipped."
                exit 0
              fi

              echo "Registering GitHub Actions runner..."

              # Registration may fail if the runner is already configured.
              # We ignore the exit code and verify afterward.
              ${pkgs.github-runner}/bin/config.sh \
                --unattended \
                --url "${cfg.url}" \
                --token "$REG_TOKEN" \
                --name "${config.networking.hostName}" \
                --labels "${lib.concatStringsSep "," cfg.labels}" \
                --replace \
                --work "${runnerDir}/_work" || true

              if [ -f ${runnerDir}/.runner ]; then
                echo "Runner registered and ready."
              else
                echo "Warning: .runner file not found after registration attempt."
              fi

              # Never fail PreStart — let run.sh handle any real connection issues.
              exit 0
            '';
            ExecStart = "${pkgs.github-runner}/bin/run.sh";
            Restart = "always";
            RestartSec = "30";
            KillMode = "process";
          };

          path = [
            pkgs.bash
            pkgs.nix
            pkgs.cachix
            pkgs.git
            pkgs.openssh
            pkgs.gnutar
            pkgs.gzip
            pkgs.curl
            pkgs.jq
            pkgs.coreutils
          ];
        };
      };
    };
}
