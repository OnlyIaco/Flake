{
  # Steam (unfree): imported by the single hosts that need it, not by a role or a desktop.
  # The module also enables 32-bit graphics drivers and the controllers' udev rules.
  flake.modules.nixos.steam = {
    programs.steam = {
      enable = true;

      # Every port stays closed: no Remote Play hosting or LAN game transfers.
      remotePlay.openFirewall = false;
      localNetworkGameTransfers.openFirewall = false;
    };
  };
}
