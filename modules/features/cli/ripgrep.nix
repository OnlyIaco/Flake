{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # ripgrep (`rg`): fast text search in files.
  flake.modules.nixos.ripgrep = {
    home-manager.sharedModules = [ homeManager.ripgrep ];
  };

  flake.modules.homeManager.ripgrep = {
    programs.ripgrep = {
      enable = true;
    };
  };
}
