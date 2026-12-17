{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
  homeManager = config.flake.modules.homeManager;
in
{
  # KDE Plasma 6: hosts import this module (it brings the shared desktop module with it).
  flake.modules.nixos.kde =
    { pkgs, ... }:
    {
      imports = [ nixos.desktop ];

      services = {
        desktopManager.plasma6 = {
          enable = true;
        };

        # Login screen: password every time (no automatic login).
        displayManager.plasma-login-manager = {
          enable = true;
        };
      };

      # Software comes from the flake, so the store has nothing to offer.
      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        discover
        qrca
        elisa
      ];

      # Don't install the KDE's Personal Information Management
      programs.kde-pim.enable = false;

      # Under Plasma, Qt apps take their colours from KDE (the Graphite scheme below):
      # Stylix's Qt target only supports qtct and would just warn.
      stylix.targets.qt.enable = false;

      home-manager.sharedModules = [
        inputs.plasma-manager.homeModules.plasma-manager
        homeManager.kde
      ];
    };

  # Plasma's look and layout, written by plasma-manager. Changes made in System Settings to
  # what is declared here are overwritten on the next rebuild: change them here instead.
  flake.modules.homeManager.kde =
    { config, lib, ... }:
    let
      colors = config.lib.stylix.colors;
      rgb =
        name:
        lib.concatMapStringsSep "," (c: colors."${name}-rgb-${c}") [
          "r"
          "g"
          "b"
        ];

      # Same mapping as Stylix's KDE target, except the accent: light grey (base06)
      # instead of blue (base0D), only in Plasma (terminal and code keep their blue).
      roles = {
        BackgroundNormal = rgb "base00";
        BackgroundAlternate = rgb "base01";
        DecorationFocus = rgb "base06";
        DecorationHover = rgb "base06";
        ForegroundNormal = rgb "base05";
        ForegroundActive = rgb "base05";
        ForegroundInactive = rgb "base05";
        ForegroundLink = rgb "base05";
        ForegroundVisited = rgb "base05";
        ForegroundNegative = rgb "base08";
        ForegroundNeutral = rgb "base0A";
        ForegroundPositive = rgb "base0B";
      };
      selection = roles // {
        BackgroundNormal = rgb "base06";
        BackgroundAlternate = rgb "base06";
        ForegroundNormal = rgb "base00";
        ForegroundActive = rgb "base00";
        ForegroundInactive = rgb "base00";
        ForegroundLink = rgb "base00";
        ForegroundVisited = rgb "base00";
      };
      effect = {
        ColorEffect = 0;
        ColorAmount = 0;
        ContrastEffect = 1;
        ContrastAmount = 0.5;
        IntensityEffect = 0;
        IntensityAmount = 0;
      };

      font = family: size: {
        inherit family;
        pointSize = size;
      };
      fonts = config.stylix.fonts;
    in
    {
      # Plasma is themed here instead (Stylix's KDE target can't change only the accent),
      # and Qt apps follow it (Stylix's Qt target only supports qtct).
      stylix.targets.kde.enable = false;
      stylix.targets.qt.enable = false;

      xdg.dataFile."color-schemes/Graphite.colors".text = lib.generators.toINI { } {
        General = {
          ColorScheme = "Graphite";
          Name = "Graphite";
        };
        "ColorEffects:Disabled" = effect;
        "ColorEffects:Inactive" = effect;
        "Colors:Window" = roles;
        "Colors:View" = roles;
        "Colors:Button" = roles;
        "Colors:Tooltip" = roles;
        "Colors:Complementary" = roles;
        "Colors:Header" = roles;
        "Colors:Selection" = selection;
        WM = {
          activeBlend = rgb "base06";
          activeBackground = rgb "base00";
          activeForeground = rgb "base05";
          inactiveBlend = rgb "base03";
          inactiveBackground = rgb "base00";
          inactiveForeground = rgb "base04";
        };
      };

      programs.plasma = {
        enable = true;

        workspace = {
          lookAndFeel = "org.kde.breezedark.desktop";
          colorScheme = "Graphite";
          iconTheme = "yet-another-monochrome-icon-set";
          cursor = {
            theme = config.stylix.cursor.name;
            size = config.stylix.cursor.size;
          };
          wallpaper = config.stylix.image;
        };

        fonts = {
          general = font fonts.sansSerif.name fonts.sizes.applications;
          fixedWidth = font fonts.monospace.name fonts.sizes.terminal;
          small = font fonts.sansSerif.name fonts.sizes.desktop;
          toolbar = font fonts.sansSerif.name fonts.sizes.desktop;
          menu = font fonts.sansSerif.name fonts.sizes.desktop;
          windowTitle = font fonts.sansSerif.name fonts.sizes.desktop;
        };

        kwin.titlebarButtons = {
          left = [ ];
          right = [
            "minimize"
            "maximize"
            "close"
          ];
        };

        # KRunner floating in the centre, opened by tapping Meta (Alfred style);
        # the menu button stays on the panel (Alt+F1).
        krunner.position = "center";
        configFile.kwinrc.ModifierOnlyShortcuts.Meta = "org.kde.krunner,/App,,toggleDisplay";

        panels = [
          {
            location = "bottom";
            floating = false;
            hiding = "none";
            widgets = [
              "org.kde.plasma.kickoff"
              {
                iconTasks.launchers = [
                  "applications:systemsettings.desktop"
                  "preferred://filemanager"
                  "preferred://browser"
                ];
              }
              "org.kde.plasma.marginsseparator"
              {
                systemTray.items.hidden = [ "org.kde.plasma.clipboard" ];
              }
              "org.kde.plasma.digitalclock"
              "org.kde.plasma.showdesktop"
            ];
          }
        ];
      };
    };
}
