{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # nix-output-monitor: live build tree, e.g. `nom build .#iso-kde` instead of `nix build`.
  flake.modules.nixos.nom = {
    home-manager.sharedModules = [ homeManager.nom ];
  };

  flake.modules.homeManager.nom =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.nix-output-monitor ];
    };
}
