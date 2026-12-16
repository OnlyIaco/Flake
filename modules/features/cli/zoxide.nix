{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # zoxide: `z <part of a path>` jumps to frequently used folders, `zi` picks one with fzf.
  flake.modules.nixos.zoxide = {
    home-manager.sharedModules = [ homeManager.zoxide ];
  };

  flake.modules.homeManager.zoxide = {
    programs.zoxide = {
      enable = true;
    };
  };
}
