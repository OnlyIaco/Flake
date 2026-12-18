{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # Vesktop: Discord client (with Vencord) instead of the official one, which refuses to start
  # until nixpkgs catches up with Discord's updates; it also shares the screen with audio on Wayland.
  # Stylix themes it (Graphite).
  flake.modules.nixos.vesktop = {
    home-manager.sharedModules = [ homeManager.vesktop ];
  };

  flake.modules.homeManager.vesktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      colors = config.lib.stylix.colors.withHashtag;
    in
    {
      programs.vesktop = {
        enable = true;

        # Both settings files are merged into writable ones instead of being read-only links:
        # what is set here wins, everything else stays editable from the app.
        mutableSettings = true;

        settings = {
          nativeTitleBar = true; # the desktop's title bar instead of Discord's own
          tray = false; # no tray icon: closing the window quits Vesktop
          arRPC = false; # no Rich Presence (on by default): others don't see what you're running
          spellCheckLanguages = [
            "it"
            "en-US"
          ];

          # Loading screen in the Graphite colours (Stylix only themes Discord itself).
          splashTheming = true;
          splashColor = colors.base05;
          splashBackground = colors.base00;
        };

        # Vencord is the copy bundled with Vesktop, which updates itself: fixes arrive within
        # hours when a Discord update breaks it (nixpkgs' would take days).
        vencord = {
          mutableSettings = true; # Stylix's theme goes here, next to plugins and the rest

          settings = {
            notifications.useNative = "always"; # desktop notifications instead of Discord's popups
          };
        };
      };

      # Skips the setup wizard, whose choices are set above or kept at their defaults. Its
      # "start with the system" box is the only default way to start on login (by creating
      # ~/.config/autostart/vesktop.desktop), so Vesktop doesn't start at login either.
      # The flag lives in state.json, which the module doesn't manage: merged the same way.
      home.activation.vesktopState = lib.hm.dag.entryAfter [ "linkGeneration" ] (
        lib.hm.generators.mkImpureConfigMerger {
          inherit pkgs;
          format = "json";
          empty = "{}";
          jqOperation = "$dynamic * $static";
          path = "${config.xdg.configHome}/vesktop/state.json";
          staticSettings = (pkgs.formats.json { }).generate "vesktop-state.json" { firstLaunch = false; };
          mode = "600";
        }
      );
    };
}
