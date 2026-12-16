{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # fastfetch: system info at a glance (run it by hand).
  flake.modules.nixos.fastfetch = {
    home-manager.sharedModules = [ homeManager.fastfetch ];
  };

  flake.modules.homeManager.fastfetch = {
    programs.fastfetch = {
      enable = true;
    };
  };
}
