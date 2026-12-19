{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Ghostty: the terminal of graphical machines. Stylix sets colours (Graphite), font and size.
  flake.modules.nixos.ghostty = {
    # Default terminal for apps and desktops following the xdg-terminal-exec spec.
    xdg.terminal-exec = {
      enable = true;
      settings.default = [ "com.mitchellh.ghostty.desktop" ];
    };

    home-manager.sharedModules = [ homeManager.ghostty ];
  };

  flake.modules.homeManager.ghostty = {
    programs.ghostty = {
      enable = true;

      settings = {
        # The desktop's own title bar (e.g. KDE's), not Ghostty's GTK one.
        window-decoration = "server";
        gtk-titlebar = false;

        # Initial size in cells (columns × rows): both must be set, or Ghostty ignores them.
        window-width = 120;
        window-height = 25;

        window-padding-x = 8;
        window-padding-y = 8;

        cursor-style = "block";
        cursor-style-blink = false;

        copy-on-select = "primary"; # selection clipboard, pasted with the middle click
        mouse-hide-while-typing = false;
        confirm-close-surface = true; # ask before closing while a command is running
      };
    };
  };
}
