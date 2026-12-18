{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # tealdeer: fast `tldr` client (short, practical examples for commands).
  flake.modules.nixos.tldr = {
    home-manager.sharedModules = [ homeManager.tldr ];
  };

  flake.modules.homeManager.tldr = {
    programs.tealdeer = {
      enable = true;
      settings.updates.auto_update = true; # refresh the pages cache when it gets old
    };
  };
}
