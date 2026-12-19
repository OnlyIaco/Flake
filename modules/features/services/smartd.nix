{
  # smartd: watches the disks' S.M.A.R.T. health and warns when one starts failing.
  # Imported by hosts with real disks (in a VM there's nothing to watch and the service fails).
  flake.modules.nixos.smartd =
    { config, ... }:
    {
      services.smartd = {
        enable = true; # every disk found at boot

        notifications = {
          wall.enable = true; # terminal message to logged-in users (default)

          # Desktop notification, where there's a graphical session.
          systembus-notify.enable = config.services.graphical-desktop.enable;
        };
      };
    };
}
