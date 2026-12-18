{
  # ungoogled-chromium: Chromium without Google services, next to Firefox (still the default).
  # It reads the policies in /etc/chromium, where Stylix sets the Graphite theme colour.
  # No Web Store: extensions are installed by hand from their .crx files.
  flake.modules.nixos.chromium =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.ungoogled-chromium ];
    };
}
