{ config, ... }:
{
  configurations.nixos.luna.homeUsers.keanu = {
    imports = with config.flake.modules.homeManager; [
      desktop-linux
      gaming
    ];
    programs.umbriel.settings.output."eDP-1".scale = 1.5;
    home.stateVersion = "26.11";
  };
}
