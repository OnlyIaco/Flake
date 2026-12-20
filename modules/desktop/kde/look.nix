let
  graphite = import ./_graphite.nix;
in
{
  # How Plasma looks: Graphite colours, YAMIS icons, cursor, wallpaper (desktop and lock screen), fonts.
  flake.modules.homeManager.kde =
    { config, ... }:
    let
      font = family: size: {
        inherit family;
        pointSize = size;
      };
      fonts = config.stylix.fonts;
      colors = config.lib.stylix.colors.withHashtag;
    in
    {
      # GTK apps (Firefox, Thunderbird, GIMP…) take Plasma's grey accent instead of Stylix's blue,
      # so selections and switches match the Qt apps next to them.
      stylix.targets.gtk.extraCss = ''
        @define-color accent_color ${colors.base06};
        @define-color accent_bg_color ${colors.base06};
        @define-color accent_fg_color ${colors.base00};
      '';

      programs.plasma = {
        workspace = {
          inherit (graphite) lookAndFeel;
          colorScheme = "Graphite";
          iconTheme = config.stylix.icons.dark;
          cursor = {
            theme = config.stylix.cursor.name;
            size = config.stylix.cursor.size;
            cursorFeedback = "None"; # no bouncing app icon next to the cursor while an app starts
          };
          wallpaper = config.stylix.image;
        };

        # Lock screen (locking without logging out): same wallpaper as the desktop.
        kscreenlocker.appearance.wallpaper = config.stylix.image;

        # One size for all of Plasma's text (Stylix's application size, set in theme.nix):
        # mixing in its desktop size left menus, toolbars and titles smaller than the rest.
        fonts = {
          general = font fonts.sansSerif.name fonts.sizes.applications;
          fixedWidth = font fonts.monospace.name fonts.sizes.terminal;
          small = font fonts.sansSerif.name fonts.sizes.applications;
          toolbar = font fonts.sansSerif.name fonts.sizes.applications;
          menu = font fonts.sansSerif.name fonts.sizes.applications;
          windowTitle = font fonts.sansSerif.name fonts.sizes.applications;
        };
      };
    };
}
