{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
  homeManager = config.flake.modules.homeManager;
in
{
  # KDE Plasma 6: hosts import `nixos.kde` (it brings the shared desktop module with it).
  # The other files in this folder add to the same `nixos.kde` and `homeManager.kde` modules.
  flake.modules.nixos.kde =
    { pkgs, ... }:
    {
      imports = [ nixos.desktop ];

      services.desktopManager.plasma6 = {
        enable = true;
      };

      # Software comes from the flake, so the store has nothing to offer.
      # Konsole is replaced by Ghostty (this also drops Dolphin's built-in terminal panel, F4).
      # No KRDP: a remote desktop server, unreachable anyway with every port closed.
      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        discover
        qrca
        elisa
        konsole
        krdp
      ];

      # Don't install the KDE's Personal Information Management
      programs.kde-pim.enable = false;

      # Under Plasma, Qt apps take their colours from KDE (the Graphite scheme, colors.nix):
      # Stylix's Qt target only supports qtct and would just warn.
      stylix.targets.qt.enable = false;

      home-manager.sharedModules = [
        inputs.plasma-manager.homeModules.plasma-manager
        homeManager.kde
      ];
    };

  # Plasma's settings, written by plasma-manager (look.nix, layout.nix). Changes made in System
  # Settings to what is declared there are overwritten on the next rebuild: change them there.
  flake.modules.homeManager.kde = {
    # Plasma is themed by look.nix instead (Stylix's KDE target can't change only the accent),
    # and Qt apps follow it (Stylix's Qt target only supports qtct).
    stylix.targets.kde.enable = false;
    stylix.targets.qt.enable = false;

    programs.plasma = {
      enable = true;

      # Ghostty as KDE's terminal: "Open Terminal Here" in Dolphin, apps that need a terminal…
      # and Firefox as its browser (System Settings → Default Applications).
      configFile.kdeglobals.General = {
        TerminalApplication = "ghostty";
        TerminalService = "com.mitchellh.ghostty.desktop";
        BrowserApplication = "firefox.desktop";
      };
      # …and on Ctrl+Alt+T (Konsole's shortcut, which is gone with it).
      shortcuts."services/com.mitchellh.ghostty.desktop"._launch = "Ctrl+Alt+T";
    };
  };
}
