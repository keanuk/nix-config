{
  description = "Keanu's Nix Configuration - Multi-platform NixOS, nix-darwin, and home-manager (dendritic)";

  # Note: For VPS hosts (bucaccio, emilyvansant, love-alaya), use deploy-rs to build remotely
  # and deploy pre-built closures. Do NOT run nixos-rebuild on the VPS itself.
  #
  # Usage: nix run .#deploy-rs -- .#bucaccio

  nixConfig = {
    extra-substituters = [
      "https://keanu.cachix.org"
      "https://nix-community.cachix.org"
      "https://noctalia.cachix.org"
      "https://umbriel.cachix.org"
      "https://niri.cachix.org"
      "https://hyprland.cachix.org"
    ];
    extra-trusted-public-keys = [
      "keanu.cachix.org-1:bnYEu6tJzXfwM5JkEhc90uEjR7cAHwaa4fwHRCYdFGg="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
    allow-import-from-derivation = "true";
  };

  inputs = {
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/*";

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    import-tree.url = "github:vic/import-tree";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    preservation.url = "github:nix-community/preservation";
    impermanence.url = "github:nix-community/impermanence";

    wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Temporarily tracks master (currently 26.11) until upstream cuts the
    # release-26.11 branch; release-26.05 fails to build fish 4.9+ completions.
    home-manager-stable = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nur.url = "github:nix-community/NUR";

    comin = {
      url = "github:nlewo/comin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin.url = "github:catppuccin/nix";

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Deliberately not following nixpkgs: builds cached on lanzaboote.cachix.org
    # are produced against upstream's own nixpkgs pin.
    lanzaboote.url = "github:nix-community/lanzaboote";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vscode-server.url = "github:nix-community/nixos-vscode-server";

    # Deliberately not following nixpkgs: builds cached on zen-browser.cachix.org
    # are produced against upstream's own nixpkgs pin.
    zen-browser.url = "github:0xc000022070/zen-browser-flake";

    # Deliberately not following nixpkgs: the hermes-agent package is pinned
    # against its own uv2nix/dependency set.
    hermes-agent.url = "github:NousResearch/hermes-agent";

    vpn-confinement.url = "github:Maroka-chan/VPN-Confinement";

    nixarr = {
      url = "github:nix-media-server/nixarr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.disko.follows = "disko";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    devenv.url = "github:cachix/devenv";

    harmonia = {
      url = "github:nix-community/harmonia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Deliberately not following nixpkgs: builds cached on noctalia.cachix.org
    # are produced against upstream's own nixpkgs pin.
    noctalia.url = "github:noctalia-dev/noctalia";

    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter";

    luciole.url = "github:noctalia-dev/luciole";

    # Deliberately not following nixpkgs: builds cached on umbriel.cachix.org
    # are produced against upstream's own nixpkgs pin on the cachix branch.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    wrapper-modules = {
      url = "github:BirdeeHub/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Deliberately not following nixpkgs: builds cached on niri.cachix.org are
    # produced against upstream's own nixpkgs pin.
    niri-wm.url = "github:niri-wm/niri";

    # Deliberately not following nixpkgs: builds cached on hyprland.cachix.org
    # are produced against upstream's own nixpkgs pin.
    hyprland.url = "github:hyprwm/hyprland";
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.flake-parts.flakeModules.modules
        (inputs.import-tree ./modules)
      ];
      _module.args.rootPath = ./.;
    };
}
