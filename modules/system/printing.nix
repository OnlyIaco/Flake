{
  # Printing, for hosts that need it (imported by the single host).
  flake.modules.nixos.printing = {
    services.printing = {
      enable = true; # CUPS: driverless (IPP Everywhere) printers work without extra drivers
      # Network printers are found through Avahi
      browsed.enable = false;
    };

    # Network printer discovery (mDNS): opens UDP port 5353.
    services.avahi = {
      enable = true;
      nssmdns4 = true; # resolve `<printer>.local` names
      openFirewall = true;
    };
  };
}
