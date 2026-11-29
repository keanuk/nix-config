current_hostname := `hostname -s`
current_username := `whoami`
backup_ext := `date +%Y%m%d-%H%M`

# List recipes
default:
    @just --list --unsorted

# Format Nix files with nixfmt-tree
fmt:
    @echo "Nix 󱄅 Formatting"
    nix fmt

# Lint Nix files with statix and deadnix
lint:
    @echo "Nix 󱄅 Linting"
    nix run nixpkgs#statix -- check .
    nix run nixpkgs#deadnix -- --fail .

# Validate flake evaluation and run checks
check:
    @echo "Flake 󱄅 Checking"
    nix eval '.#homeConfigurations."keanu@ursa".activationPackage.drvPath' > /dev/null
    nix flake check --no-build

# Validate flake with full build check
check-full:
    @echo "Flake 󱄅 Checking (full build)"
    nix flake check

# Build OS and Home configurations
build:
    @just build-host

# Switch OS and Home configurations
switch:
    @just switch-host

# Build and Switch Home configuration
home:
    @just build-home
    @just switch-home

# Build and Switch Host configuration
host:
    @just build-host
    @just switch-host

# Nix Garbage Collection
gc:
    @echo "Garbage 󰩹 Collection"
    nh clean all --keep 5

# Update flake.lock
update:
    @echo "flake.lock 󱄅 Updating "
    nix flake update

# Build Home configuration
build-home username=current_username hostname=current_hostname:
    @echo "Home Manager  Building: {{ username }}@{{ hostname }}"
    @nh home build . --configuration "{{ username }}@{{ hostname }}"

# Switch Home configuration
switch-home username=current_username hostname=current_hostname:
    @echo "Home Manager  Switching: {{ username }}@{{ hostname }}"
    @nh home switch . --configuration "{{ username }}@{{ hostname }}" --backup-extension {{ backup_ext }}

# Build OS configuration
build-host hostname=current_hostname:
    @if [ "$(uname)" = "Linux" ]; then \
      echo "NixOS  Building: {{ hostname }}"; \
      nh os build . --hostname "{{ hostname }}" -- \
        --option extra-substituters https://install.determinate.systems \
        --option extra-trusted-public-keys cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=; \
    elif [ "$(uname)" = "Darwin" ]; then \
      echo "nix-darwin 󰀵 Building: {{ hostname }}"; \
      nh darwin build . --hostname "{{ hostname }}" -- \
        --option extra-substituters https://install.determinate.systems \
        --option extra-trusted-public-keys cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=; \
    else \
      echo "Unsupported OS: $(uname)" >&2; \
      exit 1; \
    fi

# Switch OS configuration
switch-host hostname=current_hostname:
    @if [ "$(uname)" = "Linux" ]; then \
      echo "NixOS  Switching: {{ hostname }}"; \
      nh os switch . --hostname "{{ hostname }}" -- \
        --option extra-substituters https://install.determinate.systems \
        --option extra-trusted-public-keys cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=; \
    elif [ "$(uname)" = "Darwin" ]; then \
      echo "nix-darwin 󰀵 Switching: {{ hostname }}"; \
      nh darwin switch . --hostname "{{ hostname }}" -- \
        --option extra-substituters https://install.determinate.systems \
        --option extra-trusted-public-keys cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM=; \
    else \
      echo "Unsupported OS: $(uname)" >&2; \
      exit 1; \
    fi

# Deploy a VPS host via deploy-rs
deploy host:
    @echo "Deploy 󰒍 Deploying: {{ host }}"
    nix run .#deploy-rs -- .#{{ host }}

# Deploy all VPS hosts
deploy-all:
    @echo "Deploy 󰒍 Deploying all VPS hosts"
    nix run .#deploy-rs -- .#bucaccio
    nix run .#deploy-rs -- .#emilyvansant
    nix run .#deploy-rs -- .#love-alaya

# Push current host's system closure to Cachix
cachix-push-host hostname=current_hostname:
    @set -euo pipefail; \
    if [ "$(uname)" = "Linux" ]; then \
      echo "Cachix 󰅡 Pushing NixOS closure: {{ hostname }}"; \
      nix build --no-link --print-out-paths ".#nixosConfigurations.{{ hostname }}.config.system.build.toplevel" | cachix push keanu; \
    elif [ "$(uname)" = "Darwin" ]; then \
      echo "Cachix 󰅡 Pushing nix-darwin closure: {{ hostname }}"; \
      nix build --no-link --print-out-paths ".#darwinConfigurations.{{ hostname }}.system" | cachix push keanu; \
    else \
      echo "Unsupported OS: $(uname)" >&2; \
      exit 1; \
    fi

# Push current home configuration closure to Cachix
cachix-push-home username=current_username hostname=current_hostname:
    @echo "Cachix 󰅡 Pushing Home closure: {{ username }}@{{ hostname }}"
    @set -euo pipefail; \
    nix build --no-link --print-out-paths '.#homeConfigurations."{{ username }}@{{ hostname }}".activationPackage' | cachix push keanu

# Push both host and home closures to Cachix
cachix-push username=current_username hostname=current_hostname:
    @just cachix-push-host {{ hostname }}
    @just cachix-push-home {{ username }} {{ hostname }}

# Trigger the Build and Cache workflow on the self-hosted runner
ci-trigger:
    @echo "Triggering Build and Cache workflow on self-hosted runner..."
    gh workflow run build-and-cache.yml

# Generate Authelia secrets (prints to stdout for adding to SOPS)
authelia-secrets:
    @echo "🔐 Generating Authelia secrets..."
    @echo ""
    @echo "Add these to your secrets/sops/secrets.yaml:"
    @echo ""
    @echo "authelia-jwt-secret: $(openssl rand -hex 64)"
    @echo "authelia-session-secret: $(openssl rand -hex 64)"
    @echo "authelia-storage-encryption-key: $(openssl rand -hex 32)"
    @echo ""
    @echo "For the authelia-users secret, see: modules/nixos/services/authelia/default.nix"

# Generate Argon2id password hash for Authelia users
authelia-hash password:
    @if command -v authelia >/dev/null 2>&1; then \
      authelia crypto hash generate argon2 --password '{{ password }}'; \
    elif command -v docker >/dev/null 2>&1; then \
      docker run --rm authelia/authelia:latest authelia crypto hash generate argon2 --password '{{ password }}'; \
    else \
      echo "Error: Neither authelia nor docker found. Install one of them to generate hashes."; \
      echo "Alternatively, use: nix-shell -p authelia --run \"authelia crypto hash generate argon2 --password '{{ password }}'\""; \
    fi

# Export and update noctalia.toml from active Noctalia configuration
noctalia-update:
    @echo "Noctalia 🎨 Exporting noctalia.toml from active Noctalia configuration"
    @set -euo pipefail; \
    if command -v noctalia >/dev/null 2>&1; then \
      tmp=$(mktemp); \
      trap 'rm -f "$tmp"' EXIT; \
      noctalia config export > "$tmp"; \
      mv "$tmp" modules/home/desktop/noctalia/noctalia.toml; \
      echo "Successfully updated modules/home/desktop/noctalia/noctalia.toml"; \
    else \
      echo "Error: noctalia binary not found in PATH." >&2; \
      exit 1; \
    fi
