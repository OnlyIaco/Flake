{ config, ... }:
let
  nixos = config.flake.modules.nixos;
  homeManager = config.flake.modules.homeManager;
in
{
  # Shared by every desktop environment: each DE module (kde, …) imports it, hosts import the DE.
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      imports = [
        nixos.audio
        nixos.fonts
        nixos.icons
        nixos.theme

        nixos.chromium
        nixos.firefox
        nixos.ghostty
        nixos.gimp
        nixos.keepassxc
        nixos.libreoffice
        nixos.obs
        nixos.obsidian
        nixos.picard
        nixos.thunderbird
        nixos.vesktop
        nixos.vlc
        nixos.wireshark
        nixos.zed
      ];

      # xdg-open & co.: open files and links with the default application.
      environment.systemPackages = [ pkgs.xdg-utils ];

      home-manager.sharedModules = [ homeManager.desktop ];
    };

  flake.modules.homeManager.desktop =
    { pkgs, ... }:
    {
      # Graphical passphrase prompt instead of the terminal one set by the gpg feature
      # (it still falls back to the terminal when there is no graphical session, e.g. over SSH).
      services.gpg-agent.pinentry.package = pkgs.pinentry-qt;

      home.shellAliases = {
        open = "xdg-open"; # macOS style
      };
    };
}
