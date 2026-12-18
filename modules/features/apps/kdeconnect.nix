{
  # KDE Connect: phone ↔ desktop (notifications, files, clipboard, remote input).
  # Imported by the single hosts that need it: it opens TCP and UDP 1714–1764 on every network,
  # public Wi-Fi included (devices still have to be paired, and traffic is encrypted with TLS).
  flake.modules.nixos.kdeconnect = {
    programs.kdeconnect = {
      enable = true;
    };
  };
}
