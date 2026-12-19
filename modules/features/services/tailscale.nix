{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Tailscale: the private network between my machines (Syncthing and the like go over it).
  # Imported by the single hosts that need it. Joined by hand once per install:
  #   sudo tailscale up --operator=$USER   (--operator: `tailscale` commands and the tray without sudo)
  flake.modules.nixos.tailscale =
    { config, lib, ... }:
    {
      services.tailscale = {
        enable = true;

        # No logs sent to Tailscale (like telemetry elsewhere): only their support would read them.
        disableUpstreamLogging = true;

        # UDP 41641 stays closed: peers still connect directly through NAT traversal,
        # or through Tailscale's relays (DERP) when that fails.
        openFirewall = false;
      };

      # tailscaled manages its interface itself: NetworkManager (and Plasma's applet) leave it alone.
      networking.networkmanager.unmanaged = [ "tailscale0" ];

      # Tray icon only where there is a graphical session (true with any display manager).
      home-manager.sharedModules = lib.mkIf config.services.graphical-desktop.enable [
        homeManager.tailscale-systray
      ];
    };

  # Tailscale's official tray (`tailscale systray`, part of the CLI), started with the session.
  flake.modules.homeManager.tailscale-systray = {
    services.tailscale-systray = {
      enable = true;
    };
  };
}
