{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Jellyfin MPV Shim: a cast target for Jellyfin (plays in mpv), running in the background
  # with a tray icon. Imported by the single hosts that need it, not by a role or a desktop.
  flake.modules.nixos.jellyfin-mpv-shim = {
    home-manager.sharedModules = [ homeManager.jellyfin-mpv-shim ];
  };

  flake.modules.homeManager.jellyfin-mpv-shim = {
    services.jellyfin-mpv-shim = {
      enable = true;
    };
  };
}
