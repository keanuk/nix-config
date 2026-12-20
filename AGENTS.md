# AGENTS.md — Project Context for OpenAI Codex & Agents

## Project Overview

This is a multi-platform Nix configuration managing NixOS, nix-darwin, and home-manager across 14 devices (desktops, laptops, servers, VPS instances, and WSL). It uses the **dendritic pattern** with [flake-parts](https://flake.parts): every `.nix` file under `modules/` is a top-level flake-parts module, auto-imported via [`import-tree`](https://github.com/vic/import-tree). Files starting with `_` are skipped by `import-tree` and are imported by path where needed.

## Repository Structure

```
flake.nix                            # Entry point: inputs + flake-parts.lib.mkFlake + import-tree ./modules
modules/
├── flake/                           # flake-level wiring
│   ├── systems.nix                  # supported systems
│   ├── formatter.nix                # nixfmt-tree
│   ├── devshells.nix                # devenv-based dev shells (default + per-language)
│   ├── packages.nix                 # nixos-anywhere, deploy-rs
│   └── hydra.nix                    # flake.hydraJobs (no hydra input; built from flake.packages)
├── meta/
│   └── domains.nix                  # options.domains — primary domain, services, ports
├── configurations/                  # option trees → flake.{nixos,darwin,home}Configurations
│   ├── nixos.nix                    # configurations.nixos.<host>          (unstable)
│   ├── nixos-stable.nix             # configurations.nixos-stable.<host>   (VPS + ursa, stable 26.11)
│   ├── darwin.nix                   # configurations.darwin.<host>
│   ├── home-manager.nix             # configurations.homeManager + homeManager-stable
│   └── deploy-rs.nix                # derives flake.deploy.nodes from isVps=true entries
├── nixpkgs/
│   ├── overlays.nix                 # flake.overlays + options.nixpkgs.{baseConfig,baseOverlays}
│   └── _pkgs.nix                    # custom package definitions (referenced by additions overlay)
├── secrets/
│   ├── nixos.nix                    # flake.modules.nixos.sops
│   └── home.nix                     # flake.modules.homeManager.sops
├── nixos/                           # flake.modules.nixos.<role> deferredModules
│   ├── nix-settings.nix             # nix daemon + nixpkgs config + overlays (everyone needs this)
│   ├── system-packages.nix          # base packages (everyone needs this)
│   ├── base.nix                     # main NixOS base role (features opt into it from their own files)
│   ├── pc.nix, laptop.nix, vps.nix, vps-grub.nix, wsl.nix, amd.nix, intel.nix
│   ├── hardware.nix                 # firmware, fwupd, plymouth, hardware tools
│   ├── lanzaboote.nix, systemd-boot.nix
│   ├── fs.nix, swapfile.nix, preservation.nix
│   ├── ephemeral-bcachefs.nix, ephemeral-luks-btrfs.nix
│   ├── home-manager.nix             # HM-as-NixOS/Darwin-module (unstable + stable variants)
│   ├── desktop/                     # desktop role (default.nix, fonts, packages) + active DE roles
│   │                                #   (niri, umbriel, noctalia) + inactive DEs kept for later (cosmic, gnome,
│   │                                #   pantheon, plasma, hyprland)
│   ├── programs/                    # prog roles: fuse, nh, nix-ld, evolution, gamescope, steam
│   ├── services/                    # one directory per service, each with default.nix
│   ├── users/                       # keanu, kimmy
│   ├── virtualization.nix           # podman + oci-containers
│   └── fixes/                       # workaround roles: ath11k, fwupd-signed-efi,
│                                    #   network-manager-wait-online, nixarr-autobrr-secretfile,
│                                    #   nixarr-py-jellyfin-hash, rtw88,
│                                    #   transmission-apparmor-lock
├── darwin/                          # flake.modules.darwin.<role>
│   ├── base.nix, packages.nix, comin.nix
│   ├── homebrew.nix
│   └── users/keanu.nix
├── home/                            # flake.modules.homeManager.<role>
│   ├── base.nix                     # base role (shell opts into it from its own file)
│   ├── home-manager-self.nix        # autoUpgrade (standalone HM only; not used on NixOS-managed HM hosts)
│   ├── desktop-linux.nix            # profile: base + desktop + noctalia + niri + umbriel + zellij (Linux desktop)
│   ├── darwin-profile.nix           # profile: base + darwin + zellij (Darwin)
│   ├── vps-profile.nix              # profile: base only (VPS)
│   ├── wsl.nix                      # WSL profile
│   ├── server.nix                   # server-oriented role
│   ├── impermanence.nix
│   ├── darwin.nix, darwin-packages.nix    # darwin-specific apps + packages
│   ├── shell/                       # shell + shell-workstation + helix-lsp (and neovim, nh, nushell, zsh opt-in roles)
│   ├── desktop/                     # named app roles opting into desktop (and pass, cosmic, gnome, hyprland, gaming, appearance roles)
│   ├── dev/                         # dev role with language toolchains
│   ├── services/hermes/             # option-driven hermes role (programs.hermesSecrets.*)
│   └── fixes/                       # registry placeholder
└── hosts/<hostname>/                # per-host composition
    ├── default.nix                  # composes roles via with config.flake.modules.nixos / darwin
    ├── home.nix                     # writes configurations.<class>.<host>.homeUsers.<user> (auto-wires HM + standalone homeConfigurations)
    ├── _hardware-configuration.nix  # auto-generated; underscore-prefix to skip import-tree
    ├── _disko-configuration.nix     # disko config; underscore-prefix
    ├── sops.nix                     # per-host sops secrets
    ├── _raid-configuration.nix      # RAID config
    ├── _shares.nix                  # NFS/Samba shares
    └── _disko-btrfs.nix             # Btrfs disko config
```

## Key Architecture Decisions

### The Dendritic Pattern + flake-parts
- Every file under `modules/` (except those starting with `_`) is a flake-parts module.
- Files contribute features by writing to `flake.modules.<class>.<role>` where `<class>` is `nixos`, `darwin`, or `homeManager`. Multiple files writing to the same role merge automatically (deferredModule semantics).
- Hosts compose by `imports = with config.flake.modules.<class>; [ <role1> <role2> ];`.
- Files starting with `_` are skipped by `import-tree`, used for raw sub-modules referenced by path (hardware-configuration.nix, disko configs, raw HM modules pulled in by sibling default.nix files).
- **Role names are unprefixed.** A service at `modules/nixos/services/comin/default.nix` registers `flake.modules.nixos.comin`. Same for programs, fixes, users, desktop apps, etc. — the directory path conveys the category.

### Opt-in instead of central aggregation
Each feature decides which composite role(s) it belongs to from its own file. The composite roles (`base`, `server`, `pc`, `laptop`) contain only the inline configuration they own; they never list other features. Pattern:

```nix
# modules/nixos/services/comin/default.nix
{ config, inputs, ... }:
{
  flake.modules.nixos.comin = _: {
    imports = [ inputs.comin.nixosModules.comin ];
    services.comin = { ... };
  };

  # comin opts itself into the server role
  flake.modules.nixos.server = config.flake.modules.nixos.comin;
}
```

Multiple files writing `flake.modules.nixos.base = X` are merged via deferredModule semantics — each definition becomes one entry in `base.imports`. A feature can opt into multiple parents (e.g. `smartd` opts into `pc`, `laptop`, *and* `server`). Hosts that want a feature stand-alone import it directly by its plain role name.

Currently:
- `base` auto-includes: `nix-settings`, `system-packages`, `sops`, `apparmor`, `tailscale`, `fuse`, `nh`, `nix-ld`.
- `server` auto-includes: `authelia`, `cloudflared`, `cockpit`, `comin`, `forgejo`, `dashy`, `home-assistant`, `immich`, `nextcloud`, `nixarr`, `ollama`, `openssh`, `openvscode-server`, `open-webui`, `smartd`, `virtualization`, `vscode-server`.
- `pc` and `laptop` auto-include: `comin-desktop`, `smartd`, `openssh`, `virtualization`.
- `darwin.base` auto-includes: `packages`, `comin`.
- `vps` auto-includes: `openssh`.
- `desktop` auto-includes: `evolution`, `gamescope`, `steam`, `geoclue2`, `udev`.
- `lanzaboote` auto-includes: `fwupd-signed-efi` (fix; makes capsule updates work under Secure Boot).
- `homeManager.noctalia` auto-includes: `luciole`.

Roles that *don't* auto-opt-in (host imports them explicitly): the desktop environment roles (`niri`, `umbriel`, `noctalia`, `cosmic`, `gnome`, `pantheon`, `plasma`, `hyprland`), `desktop`, `lanzaboote`, `systemd-boot`, `vps-grub`, `hetzner-vps`, `hardware`, `amd`, `intel`, `cellular`, `wsl`, `vps`, `static-website`, `fs`, `swapfile`, `preservation`, `ephemeral-bcachefs`, `ephemeral-luks-btrfs`, `rtw88`, `nfs-data`, `home-manager`, `home-manager-stable`, `keanu`, `kimmy`, `btrfs`, `ollama-medium`, `ollama-high`, `github-runner`, `harmonia`.

### Configuration Output
- `flake.nixosConfigurations` is built from `configurations.nixos.<host>.module` (unstable) and `configurations.nixos-stable.<host>.module` (stable channel — VPS hosts and ursa).
- `flake.darwinConfigurations` is built from `configurations.darwin.<host>.module`.
- `flake.homeConfigurations."<user>@<host>"` is auto-derived from `configurations.{nixos,nixos-stable,darwin}.<host>.homeUsers.<user>` (and also supports manual entries in `configurations.homeManager` / `configurations.homeManager-stable`).
- `flake.deploy.nodes.<host>` is auto-derived from `configurations.nixos-stable.<host>` entries with `isVps = true`.

### Stable vs Unstable
- Most hosts use `nixpkgs` (unstable) and `home-manager`.
- VPS hosts (and ursa) use `nixpkgs-stable` (26.11) and `home-manager-stable` for reliability.
- Both `pkgs.unstable.*` and `pkgs.stable.*` are exposed via overlays for cross-channel access.

### Secrets Management
- SOPS with age encryption, keys listed in `.sops.yaml`.
- NixOS-side: `flake.modules.nixos.sops` (imported by base role).
- HM-side: `flake.modules.homeManager.sops` (opt-in per host).
- Per-host secret declarations live in `modules/hosts/<host>/sops.nix`.
- Default sops file is resolved via `_module.args.rootPath` set in `flake.nix`.

### Centralized Domain Config
- `modules/meta/domains.nix` defines `options.domains` — primary domain, auth domain, email, and service entries (subdomain, ports, requiresAuth, etc.).
- Service modules read `config.domains` at flake-parts scope and capture values via closure into the inner deferredModule (avoids specialArgs threading).

### Overlays
- `modules/nixpkgs/overlays.nix` defines `flake.overlays = { additions; unstable-packages; stable-packages; default; }`, `options.nixpkgs.baseConfig`, and `options.nixpkgs.baseOverlays` — the shared nixpkgs policy and overlay set applied by every nixpkgs instantiation: `modules/nixos/nix-settings.nix` (NixOS), `modules/darwin/base.nix` (darwin), and `modules/configurations/home-manager.nix` (standalone HM). Reference `config.nixpkgs.baseConfig` and `config.nixpkgs.baseOverlays` instead of duplicating them.
- Custom packages live in `modules/nixpkgs/_pkgs.nix`.

### Ollama Model Tiers
- Base service: `flake.modules.nixos.ollama` (gemma4:e2b for resource-constrained hosts).
- Medium list: `flake.modules.nixos.ollama-medium` (laptops, mini PCs).
- High-end list: `flake.modules.nixos.ollama-high` (workstations/servers: ursa, titan).
- All three are defined in `modules/nixos/services/ollama/default.nix`.

### VPS Deployment
- VPS hosts use `deploy-rs` (declared via `configurations.nixos-stable.<host>.{isVps,deploy}`).
- Initial provisioning via `nixos-anywhere`.
- Use `just deploy <hostname>` or `nix run .#deploy-rs -- .#<hostname>`.

## Hosts Quick Reference

| Host | Platform | Arch | Role | Channel |
|------|----------|------|------|---------|
| beehive | NixOS | x86_64 | Desktop (Beelink SER9 Pro) | unstable |
| earth | NixOS | x86_64 | Mini PC (Intel NUC 10) | unstable |
| hyperion | NixOS | x86_64 | Laptop (HP EliteBook 845 G8) | unstable |
| luna | NixOS | x86_64 | Laptop (Lenovo ThinkPad X1 13th Gen) | unstable |
| mars | NixOS/WSL | aarch64 | WSL (ThinkPad X13s) | unstable |
| miranda | NixOS | x86_64 | Laptop (HP EliteBook 1030 G2) | unstable |
| phoebe | NixOS | x86_64 | Laptop (ThinkPad P14s AMD Gen 5) | unstable |
| tethys | NixOS | x86_64 | Mini PC (Zotac ZBox) | unstable |
| titan | NixOS | x86_64 | Desktop (CyberPowerPC, AMD GPU) | unstable |
| ursa | NixOS | x86_64 | Home server (AMD, RX 9070 XT) | stable |
| salacia | Darwin | aarch64 | Desktop (Mac Mini 2024) | unstable |
| bucaccio | NixOS VPS | x86_64 | Static website (Hetzner) | stable |
| emilyvansant | NixOS VPS | x86_64 | Static website (Hetzner) | stable |
| love-alaya | NixOS VPS | x86_64 | Static website (Hetzner) | stable |

## Coding Conventions

### Nix Style
- Format with `nixfmt-tree` (the flake's formatter). Run `nix fmt`.
- Use `lib.mkDefault` for values that hosts should be able to override easily.
- Use `lib.mkForce` sparingly, only when a mixin must override a base setting.
- Prefer `{ ... }:` or named args over `_:` unless the module genuinely uses no arguments.
- Workaround/fix files include: issue link, status, last-checked date, removal condition.

### Adding a Feature
- One feature per directory under the appropriate `modules/<class>/...` subtree, with `default.nix` as the entry point. Auxiliary files in the same directory either contribute to the same role (multiple writes merge) or are underscore-prefixed for path-imports.
- Outer wrapper takes the flake-parts arguments (`{ config, inputs, lib, ... }`) it needs.
- Body assigns `flake.modules.<class>.<role> = { ... };` using the same plain name as the directory.
- Inner module body is a regular NixOS / nix-darwin / home-manager module taking its own `{ pkgs, lib, config, ... }` args.
- For closure-capture of flake-parts values into the inner module (e.g. `config.domains` from outer scope), pre-compute in a `let` block.
- If the feature should be part of `base`, `server`, `pc`, etc., add a single line:
  ```nix
  flake.modules.nixos.base = config.flake.modules.nixos.<myrole>;
  ```
  Don't edit the parent role's file — the opt-in lives with the feature.

### Adding a New Host
1. Create `modules/hosts/<hostname>/default.nix` writing to `configurations.nixos.<hostname>.module` (or `nixos-stable` for VPS, `darwin` for macOS).
2. Compose roles via `imports = with config.flake.modules.nixos; [ ... ];`.
3. Copy `hardware-configuration.nix` (and any disko config) to the host folder with an `_` prefix.
4. Create `modules/hosts/<hostname>/home.nix` writing `configurations.<class>.<host>.homeUsers.<user>` (automatically wires both `home-manager.users.<user>` and standalone `homeConfigurations."<user>@<host>"`).
5. For VPS: set `isVps = true; deploy = { hostname = "..."; sshUser = "..."; };` and `staticWebsite = { domain = "..."; webRoot = "..."; };`.

### Linting

Before committing, always run:

1. `nix fmt` — format with `nixfmt-tree`.
2. `deadnix <file>` — detect unused variables.
3. `statix check <file>` — catch common Nix anti-patterns.

All three are available via `nix develop --impure` (devenv's flakes integration requires `--impure` so it can resolve the project directory; plain `nix develop` fails with a read-only store error).

### Testing Changes
- `nix flake check --no-build` — validate flake evaluation.
- `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` — spot-check a host evaluates.
- `nix eval --raw '.#homeConfigurations."<user>@<host>".activationPackage.drvPath'` — spot-check a HM config evaluates.
- New files must be `git add`ed before Nix can see them (flakes only see tracked files).
