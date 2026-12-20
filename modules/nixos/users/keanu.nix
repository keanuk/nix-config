{
  flake.modules.nixos.keanu =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    {
      users.users.keanu = {
        isNormalUser = true;
        uid = 1000;
        home = "/home/keanu";
        description = "Keanu Kerr";
        extraGroups = [
          "wheel"
          "networkmanager"
          "podman"
          "ollama"
          "dialout"
        ];
        shell = pkgs.fish;
        hashedPasswordFile = lib.mkIf (
          config.sops.secrets ? user-keanu-password
        ) config.sops.secrets.user-keanu-password.path;
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICP+F1NN7ilYQdrDouylmVIJK3szsurUSl/ZtTWB2rE keanu@beehive"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILLEUWoP0i8HXYazjxNslNw0LBHemER7XTZOEhZIoVuC keanu@mars"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILUTr3M6BDAKYKmiFK0azvcJqTMdkxGqmFDYtwg7tFkt keanu@mars-wsl"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOYuGM8TymDA4CwoFJUo2jJv0kVFYxEBOHmCuTgGcwaa keanu@phoebe"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINWMzYrXSIYdnLCK+Tvg37gZtKhRimeo/0KuGc39jWen keanu@salacia"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFMejX8oSoN9Jp4HQcyGj9PZoLz30w3hty2lw6vWv5ab keanu@titan"
        ];
      };
    };
}
