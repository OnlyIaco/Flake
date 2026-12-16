{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # btop: process and resource monitor.
  flake.modules.nixos.btop = {
    home-manager.sharedModules = [ homeManager.btop ];
  };

  flake.modules.homeManager.btop = {
    programs.btop = {
      enable = true;
    };
  };
}
