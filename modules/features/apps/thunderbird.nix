{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Thunderbird: the mail client of graphical machines (KDE's KMail is not installed).
  flake.modules.nixos.thunderbird = {
    programs.thunderbird = {
      enable = true;

      policies = {
        DisableAppUpdate = true; # updated by the flake
        DisableTelemetry = true;
      };
    };

    home-manager.sharedModules = [ homeManager.thunderbird ];
  };

  flake.modules.homeManager.thunderbird = {
    # Default mail client: mailto: links and .eml files.
    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "x-scheme-handler/mailto" = "thunderbird.desktop";
        "message/rfc822" = "thunderbird.desktop";
      };
    };
  };
}
