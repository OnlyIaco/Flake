{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # GitHub CLI for every Home Manager user, also used by git to authenticate to GitHub.
  # Log in once per machine with `gh auth login` (the token stays out of the repo).
  flake.modules.nixos.gh = {
    home-manager.sharedModules = [ homeManager.gh ];
  };

  flake.modules.homeManager.gh = {
    programs.gh = {
      enable = true;
      # git credential helper for github.com and gist.github.com (enabled by default).
      gitCredentialHelper.enable = true;
      settings = {
        git_protocol = "https";
        telemetry = "disabled";
      };
    };
  };
}
