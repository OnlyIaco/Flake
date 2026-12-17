{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
  homeManager = config.flake.modules.homeManager;

  lookAndFeel = "org.kde.breezedark.desktop";
  iconTheme = "yet-another-monochrome-icon-set";

  # Graphite colour scheme (INI sections), from the Stylix palette. Same mapping as Stylix's
  # KDE target, except the accent: light grey (base06) instead of blue (base0D), only in
  # Plasma (terminal and code keep their blue).
  graphiteScheme =
    { lib, colors }:
    let
      rgb =
        name:
        lib.concatMapStringsSep "," (c: colors."${name}-rgb-${c}") [
          "r"
          "g"
          "b"
        ];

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
    in
    {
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
in
{
  # KDE Plasma 6: hosts import this module (it brings the shared desktop module with it).
  flake.modules.nixos.kde =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      ini = lib.generators.toINI { };
      fonts = config.stylix.fonts;
      kdeFont = name: size: "${name},${toString size},-1,5,50,0,0,0,0,0";

      scheme = graphiteScheme {
        inherit lib;
        inherit (config.lib.stylix) colors;
      };

      # The login screen runs a small Plasma session as the `plasmalogin` user, which doesn't
      # see iaco's settings: give it the same look (KDE's "Apply Plasma Settings" does the same).
      # kdeglobals already carries the colours, so it's dark from the first frame.
      greeterConfig = {
        kdeglobals = pkgs.writeText "plasmalogin-kdeglobals" (
          ini (
            scheme
            // {
              General = scheme.General // {
                font = kdeFont fonts.sansSerif.name fonts.sizes.applications;
                fixed = kdeFont fonts.monospace.name fonts.sizes.terminal;
              };
              Icons.Theme = iconTheme;
              KDE.LookAndFeelPackage = lookAndFeel;
            }
          )
        );
        kcminputrc = pkgs.writeText "plasmalogin-kcminputrc" (ini {
          Mouse = {
            cursorTheme = config.stylix.cursor.name;
            cursorSize = config.stylix.cursor.size;
          };
        });
      };
      greeterHome = "/var/lib/plasmalogin";
      greeterDataDirs = lib.concatStringsSep ":" [
        "${config.services.displayManager.sessionData.desktops}/share"
        "/run/current-system/sw/share"
      ];
    in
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

      # Login screen wallpaper. Written by hand: KDE nests groups as [A][B][C], and the `settings`
      # option would escape those brackets.
      environment.etc."plasmalogin.conf.d/50-wallpaper.conf".text = ''
        [Greeter]
        WallpaperPluginId=org.kde.image

        [Greeter][Wallpaper][org.kde.image][General]
        Image=file://${config.stylix.image}
      '';

      # The NixOS module gives the login screen only the session list as data directories,
      # so it can't find system themes (Graphite, YAMIS, Breeze Dark) and falls back to the
      # light defaults: add the system profile too, for the daemon and the greeter session.
      systemd.services.plasmalogin.environment.XDG_DATA_DIRS = lib.mkForce greeterDataDirs;
      systemd.user.services.plasma-login.environment.XDG_DATA_DIRS = lib.mkForce greeterDataDirs;

      # System-wide, so both the user sessions and the login screen find it.
      environment.systemPackages = [
        (pkgs.writeTextDir "share/color-schemes/Graphite.colors" (ini scheme))
      ];

      # Writes the login screen's look before it starts, at every boot (and rebuild). It runs as
      # `plasmalogin` so the files are its own and stay writable (Plasma stores the applied colours
      # there); tmpfiles can't do it, it refuses root-owned files in a folder owned by another user.
      systemd.services.plasmalogin-theme = {
        description = "Login screen look (same as the desktop)";
        wantedBy = [ "plasmalogin.service" ];
        before = [ "plasmalogin.service" ];
        serviceConfig = {
          Type = "oneshot";
          User = "plasmalogin";
          Group = "plasmalogin";
        };
        script = ''
          install -d -m 0750 ${greeterHome}/.config
        ''
        + lib.concatStrings (
          lib.mapAttrsToList (file: source: ''
            rm -f ${greeterHome}/.config/${file}
            install -m 0640 ${source} ${greeterHome}/.config/${file}
          '') greeterConfig
        );
      };

      # Software comes from the flake, so the store has nothing to offer.
      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        discover
        qrca
        elisa
      ];

      # Don't install the KDE's Personal Information Management
      programs.kde-pim.enable = false;

      # Under Plasma, Qt apps take their colours from KDE (the Graphite scheme above):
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
    { config, ... }:
    let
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

      programs.plasma = {
        enable = true;

        workspace = {
          inherit lookAndFeel iconTheme;
          colorScheme = "Graphite";
          cursor = {
            theme = config.stylix.cursor.name;
            size = config.stylix.cursor.size;
          };
          wallpaper = config.stylix.image;
        };

        # Lock screen (locking without logging out): same wallpaper as the desktop.
        kscreenlocker.appearance.wallpaper = config.stylix.image;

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
