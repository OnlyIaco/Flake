{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # SSH client for every machine: ~/.ssh/config and an agent for the session.
  # On Plasma, key passphrases are kept in KWallet through ksshaskpass: the first time a key is
  # used, tick "Remember password"; from then on it's added to the agent without asking.
  flake.modules.nixos.ssh =
    { config, lib, ... }:
    let
      plasma = config.services.desktopManager.plasma6.enable;
    in
    {
      programs.ssh = {
        # OpenSSH's agent as a user service. SSH_AUTH_SOCK is exported to the whole session,
        # graphical apps included (git in Zed, Dolphin's sftp://), not only to shells.
        startAgent = true;

        # Passphrase prompt: ksshaskpass, already chosen by the Plasma module (reads and stores KWallet).
        enableAskPassword = plasma;
      };

      # Ask through ksshaskpass from a terminal too (without a display, it falls back to the terminal).
      environment.sessionVariables = lib.mkIf plasma {
        SSH_ASKPASS_REQUIRE = "prefer";
      };

      home-manager.sharedModules = [ homeManager.ssh ] ++ lib.optional plasma homeManager.ssh-kwallet;
    };

  flake.modules.homeManager.ssh = {
    programs.ssh = {
      enable = true;
      # No implicit "Host *" block: OpenSSH's own defaults apply.
      enableDefaultConfig = false;

      settings = {
        "*" = {
          setEnv = "TERM=xterm-256color";
        };

        # identitiesOnly: offer only this key, not every key the agent holds (with several keys
        # loaded, the forge would take the first one it knows, possibly the wrong account).
        "github.com" = {
          user = "git";
          identityFile = "~/.ssh/GitHubKey";
          identitiesOnly = true;
        };

        "gitlab.com" = {
          user = "git";
          identityFile = "~/.ssh/GitLabKey";
          identitiesOnly = true;
        };
      };
    };
  };

  # Plasma only: keys go into the agent on first use, their passphrase coming from KWallet.
  flake.modules.homeManager.ssh-kwallet = {
    programs.ssh.settings."*".addKeysToAgent = "yes";
  };
}
