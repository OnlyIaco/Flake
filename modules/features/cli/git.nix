{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Git for every Home Manager user (identity and signing are set per user / in the gpg feature).
  flake.modules.nixos.git = {
    home-manager.sharedModules = [ homeManager.git ];
  };

  flake.modules.homeManager.git = {
    programs.git = {
      enable = true;

      settings = {
        init.defaultBranch = "main";
        push.autoSetupRemote = true; # first push of a new branch without `-u origin <branch>`
        pull.rebase = true; # put local commits on top instead of merge commits
        fetch.prune = true; # drop branches deleted on the remote
        rebase.autoStash = true; # stash and restore uncommitted changes around a rebase
      };
    };

    home.shellAliases = {
      gs = "git status";
    };
  };
}
