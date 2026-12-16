{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # bat: `cat` with syntax highlighting (used as `bat`, cat is left alone).
  flake.modules.nixos.bat = {
    home-manager.sharedModules = [ homeManager.bat ];
  };

  flake.modules.homeManager.bat = {
    programs.bat = {
      enable = true;
    };
  };
}
