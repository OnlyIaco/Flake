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
    in
    {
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

        fonts = {
          general = font fonts.sansSerif.name fonts.sizes.applications;
          fixedWidth = font fonts.monospace.name fonts.sizes.terminal;
          small = font fonts.sansSerif.name fonts.sizes.desktop;
          toolbar = font fonts.sansSerif.name fonts.sizes.desktop;
          menu = font fonts.sansSerif.name fonts.sizes.desktop;
          windowTitle = font fonts.sansSerif.name fonts.sizes.desktop;
        };
      };
    };
}
