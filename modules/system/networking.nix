{
  flake.modules.nixos.networking = {
    networking = {
      networkmanager = {
        enable = true;
        dns = "systemd-resolved"; # hands each connection's DNS to resolved (below)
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

    # systemd-resolved owns /etc/resolv.conf: NetworkManager and Tailscale both feed it, so
    # tailnet names go to Tailscale's DNS and everything else to the network's own (otherwise
    # tailscaled and NetworkManager would overwrite each other's resolv.conf).
    services.resolved = {
      enable = true;

      settings.Resolve = {
        LLMNR = false; # Windows-era LAN name lookups, spoofable and unneeded
        MulticastDNS = false; # .local names are Avahi's, where printing enables it
      };
    };

    # Wi-Fi regulatory domain (allowed channels and power): Italy from boot, instead of the
    # restrictive "world" domain until an access point announces its country.
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom="IT"
    '';
  };
}
