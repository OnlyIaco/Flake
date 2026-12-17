let
  graphite = import ./_graphite.nix;
in
{
  # Login screen (Plasma Login Manager): password every time (no automatic login),
  # with the same look as the desktop.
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

      scheme = graphite.scheme {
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
              Icons.Theme = config.stylix.icons.dark;
              KDE.LookAndFeelPackage = graphite.lookAndFeel;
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
      services.displayManager.plasma-login-manager = {
        enable = true;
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
    };
}
