{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # fd: simpler and faster `find`.
  flake.modules.nixos.fd = {
    home-manager.sharedModules = [ homeManager.fd ];
  };

  flake.modules.homeManager.fd = {
    programs.fd = {
      enable = true;
    };
  };
}
