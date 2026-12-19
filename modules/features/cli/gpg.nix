{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # GnuPG and its agent for every Home Manager user. Keys and git signing are per user (users/).
  flake.modules.nixos.gpg = {
    home-manager.sharedModules = [ homeManager.gpg ];

    environment.sessionVariables = {
      PINENTRY_KDE_USE_WALLET = 1;
    };
  };

  flake.modules.homeManager.gpg =
    { lib, pkgs, ... }:
    {
      programs.gpg = {
        enable = true;
      };

      # Remembers the passphrase: asked again after 1 hour unused, or 8 hours in any case.
      services.gpg-agent = {
        enable = true;
        defaultCacheTtl = 3600;
        maxCacheTtl = 28800;

        # Passphrase prompt in the terminal: works everywhere (SSH, no DE).
        # Machines with a desktop override it with a graphical one.
        pinentry.package = lib.mkDefault pkgs.pinentry-curses;
      };
    };
}
