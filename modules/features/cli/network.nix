{
  # Network tools, system-wide.
  flake.modules.nixos.network =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        curl
        wget
        aria2 # multi-connection / torrent downloads
        dnsutils # dig, nslookup
        whois
        traceroute
        iperf3 # bandwidth tests (as a server it needs port 5201 open on that host)
      ];
    };
}
