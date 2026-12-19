{ config, ... }:
let
  nixos = config.flake.modules.nixos;
  homeManager = config.flake.modules.homeManager;
in
{
  # Syncthing: imported by the single hosts that sync (the hub below for the server).
  # Devices and folders are managed from the web page (127.0.0.1:8384). Ports are opened by
  # each host (e.g. 22000 on tailscale0): with discovery off, peers are added with their address.
  # Runs as iaco with files in /home/iaco; the hub uses a dedicated system user.
  flake.modules.nixos.syncthing =
    { config, lib, ... }:
    {
      services.syncthing = {
        enable = true;

        # Defaults only, so the hub can replace them with its own user.
        user = lib.mkDefault "iaco";
        group = lib.mkDefault "users";
        dataDir = lib.mkDefault "/home/iaco";

        # Devices and folders are managed from the web page
        overrideDevices = false;
        overrideFolders = false;

        # Connect only over Tailscale: no public discovery, relays or NAT traversal
        settings.options = {
          globalAnnounceEnabled = false;
          localAnnounceEnabled = false;
          relaysEnabled = false;
          natEnabled = false;
          urAccepted = -1; # usage reporting declined
        };
      };

      # Tray icon only where there is a graphical session (true with any display manager).
      home-manager.sharedModules = lib.mkIf config.services.graphical-desktop.enable [
        homeManager.syncthing-tray
      ];
    };

  # The server every machine syncs with: always on, it keeps old versions of what others change.
  # Every hub has to accept connections (with discovery off, clients only connect to it), so
  # the host opens the port itself, on the interface clients come from, e.g. over Tailscale:
  #   networking.firewall.interfaces.tailscale0 = {
  #     allowedTCPPorts = [ 22000 ];
  #     allowedUDPPorts = [ 22000 ]; # QUIC
  #   };
  flake.modules.nixos.syncthing-hub =
    { lib, ... }:
    {
      imports = [ nixos.syncthing ];

      # Dedicated system user, data in /var/lib/syncthing. Priority 900: above the defaults
      # in `syncthing` (mkDefault, 1000), below a plain value set by the host (100).
      services.syncthing = {
        user = lib.mkOverride 900 "syncthing";
        group = lib.mkOverride 900 "syncthing";
        dataDir = lib.mkOverride 900 "/var/lib/syncthing";

        # Template for new folders (also those added from the web page): when another device
        # deletes or overwrites a file, old versions stay here for a year, thinned out over time.
        # Same disk, so not a backup: it covers mistakes that sync everywhere.
        settings.defaults.folder.versioning = {
          type = "staggered";
          params.maxAge = toString (365 * 24 * 60 * 60); # seconds
        };
      };
    };

  # Syncthing Tray: status, conflicts and pausing from the panel. On first start its wizard
  # finds the local instance (~/.config/syncthing).
  flake.modules.homeManager.syncthing-tray = {
    services.syncthing.tray = {
      enable = true;
    };
  };
}
