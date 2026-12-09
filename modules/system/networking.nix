{
  flake.modules.nixos.networking = {
    networking = {
      networkmanager = {
        enable = true;
      };

      # nftables backend; the usual `networking.firewall.*` options still apply.
      nftables = {
        enable = true;
      };

      # Every port closed: services open their own via `allowedTCPPorts`/`allowedUDPPorts`.
      firewall = {
        enable = true;
        allowedTCPPorts = [ ];
        allowedUDPPorts = [ ];
      };

      # Disable DHCP as it's managed by NetworkManager
      useDHCP = false;
    };
  };
}
