# GitHub Actions Workflows

This directory contains the CI/CD workflows for this NixOS configuration repository.

## Workflows Overview

### Linting and Formatting

- **`lint.yml`** - Runs formatting, `statix`, `deadnix`, and flake evaluation checks
- **`deadnix-check.yml`** - Runs a standalone unused-code check with `deadnix`
- **`format-check.yml`** - Runs a standalone formatting check with `nix fmt`

### Build and Evaluation

- **`build-check.yml`** - Evaluates all NixOS and Darwin configurations to ensure they are valid, and promotes `deployed/darwin` on `main` pushes once Darwin evaluation passes
  - **Note:** Only evaluates configurations, does not build them (see limitations below)
- **`build-and-cache.yml`** - Builds all x86_64-linux NixOS and Home configurations on the self-hosted ursa runner, pins GC roots for Harmonia, pushes closures to Cachix, deploys VPS hosts via `deploy-rs`, and promotes `deployed/nixos` once all NixOS builds succeed

### Maintenance

- **`update-flake.yml`** - Automatically updates `flake.lock` every 2 days via `DeterminateSystems/update-flake-lock` and auto-merges when evaluation checks pass
- **`link-check.yml`** - Checks for broken links in Markdown and Nix files (weekly)
- **`release.yml`** - Creates GitHub releases when tags are pushed

## Disk Space Limitations

GitHub Actions runners have limited disk space:
- **ubuntu-latest**: ~14GB free by default, ~25-30GB after aggressive cleanup
- **macos-latest**: Similar constraints

### Why We Don't Build Full System Configurations on GitHub Hosted Runners

Full NixOS system builds can easily exceed **50-75GB** including:
- Base system packages
- Desktop environments (GNOME, KDE, etc.)
- Development tools
- All dependencies and closures

This exceeds GitHub Actions' available disk space, causing builds to fail with "No space left on device" errors.

### What We Do Instead

1. **Evaluation Only** - The `build-check.yml` workflow evaluates configurations to ensure they are syntactically correct and all references resolve properly, without actually building anything.

2. **Self-Hosted Builds** - The `build-and-cache.yml` workflow builds all x86_64-linux NixOS and Home configurations plus flake packages on `ursa`, then pushes their closures to Cachix.

3. **Local Builds** - Use `just build-host` or `just build-home` for immediate local validation without switching.

## Self-Hosted Runner (ursa)

A self-hosted GitHub Actions runner is configured on `ursa` (the AMD home server). It automatically builds all x86_64-linux configurations on every push to `main`, pins per-host GC roots under `/var/lib/github-runner/nix-config/gcroots/` so Harmonia (`cache.oranos.org`) retains the latest closures across garbage collection, pushes closures to Cachix, and fast-forwards the `deployed/nixos` branch once all NixOS builds pass.

### Deployment Branches (`comin`)

- **`main`** — Tracked directly by `ursa` (`server` role, `operation = "switch"`) so the build host stays self-healing and cannot deadlock on its own CI runner.
- **`deployed/nixos`** — Fast-forwarded by `build-and-cache.yml` after all NixOS builds succeed on `ursa`. Tracked by `pc` and `laptop` hosts (`comin-desktop`, `operation = "boot"` + desktop notifications) so they pull pre-built closures from Harmonia/Cachix instead of building locally.
- **`deployed/darwin`** — Fast-forwarded by `build-check.yml` after `eval-darwin` succeeds on `macos-latest`. Tracked by `salacia` (`darwin.comin`, `operation = "switch"`).
- **VPS hosts (`bucaccio`, `emilyvansant`, `love-alaya`)** — Deployed automatically by `deploy-vps` in `build-and-cache.yml` from `ursa` using `deploy-rs` over SSH as the dedicated `nix-deploy` user, authenticated with `sops.secrets.vps-deploy-key` kept local to `ursa`.

- **Workflow:** `build-and-cache.yml`
- **Labels:** `self-hosted`, `nixos`, `x86_64-linux`
- **What it builds:**
  - All x86_64-linux NixOS configs (beehive, earth, hyperion, luna, miranda, phoebe, tethys, titan, ursa, bucaccio, emilyvansant, love-alaya)
  - All x86_64-linux Home configs
  - All flake packages

### NixOS-managed runner

The runner is managed declaratively via `modules/nixos/services/github-runner/` and enabled on ursa in `modules/hosts/ursa/_github-runner.nix`.

**Token setup:**
1. Generate a GitHub Personal Access Token (classic) with `repo` scope at https://github.com/settings/tokens
2. Add it to `secrets/sops/secrets.yaml` as `github-runner-token: <token>`
3. Run `just switch-host ursa` to activate
4. The runner auto-registers with GitHub on first start

### Manual runner setup (fallback)

If you need a runner on a different machine:
```bash
cd /opt
sudo mkdir actions-runner && cd actions-runner
sudo chown $USER:$USER .

curl -o actions-runner-linux-x64-2.311.0.tar.gz -L \
  https://github.com/actions/runner/releases/download/v2.311.0/actions-runner-linux-x64-2.311.0.tar.gz
tar xzf ./actions-runner-linux-x64-2.311.0.tar.gz

./config.sh --url https://github.com/keanuk/nix-config --token YOUR_TOKEN
sudo ./svc.sh install
sudo ./svc.sh start
```

## Cache Strategy

- **magic-nix-cache** is enabled on every workflow that runs Nix via `DeterminateSystems/magic-nix-cache-action@v14`. It uses the GitHub Actions built-in cache to share builds between workflow runs, costs nothing, and falls back to `https://cache.nixos.org` on rate-limit errors (`HTTP error 418`).
- The official NixOS cache at `https://cache.nixos.org` is always available as a fallback
- Cachix is used for custom packages to speed up local development

## Troubleshooting

### "No space left on device"
This means a build exceeded available disk space. Options:
1. Move the build to a self-hosted runner
2. Reduce the size of what's being built
3. Use evaluation-only checks instead of full builds

### "HTTP error 418" from magic-nix-cache
This is a transient GitHub API rate-limit issue. The caching daemon and Nix both handle this gracefully and won't cause your CI to fail. The workflow will fall back to the official NixOS cache automatically.

### Build times out
GitHub Actions has a 6-hour limit per job and 72 hours per workflow. Large builds may need to be split into smaller jobs or moved to self-hosted runners.

## Contributing

When adding new workflows:
- Test locally with `act` if possible
- Consider disk space requirements
- Use evaluation instead of building when possible
- Add appropriate error handling
- Document any new workflows in this README