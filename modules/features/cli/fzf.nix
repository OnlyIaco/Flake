{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # fzf: fuzzy finder. In zsh: Ctrl+R history, Ctrl+T files, Alt+C cd into a folder.
  flake.modules.nixos.fzf = {
    home-manager.sharedModules = [ homeManager.fzf ];
  };

  flake.modules.homeManager.fzf = {
    programs.fzf = {
      enable = true;
      enableZshIntegration = true;
    };
  };
}
