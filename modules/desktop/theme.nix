{ inputs, ... }:
{
  # One palette for everything graphical (Plasma, GTK, Konsole, Zed…) and for the CLI tools
  # (bat, btop, fzf…): Stylix also themes every Home Manager user through its integration.
  flake.modules.nixos.theme =
    { pkgs, ... }:
    {
      imports = [ inputs.stylix.nixosModules.stylix ];

      stylix = {
        enable = true;
        polarity = "dark";

        # Stylix master is the branch for nixos-unstable, but its release label lags behind
        # (26.11 while unstable is 27.05): the check would warn on every build.
        enableReleaseChecks = false;

        # Graphite: grey interface, desaturated accents (still readable in diffs and errors).
        base16Scheme = {
          scheme = "Graphite";
          slug = "graphite"; # used in generated file names
          variant = "dark"; # read by app themes generated from the scheme (e.g. Zed's appearance)
          author = "Iaco";
          # Interface: backgrounds → text.
          base00 = "111111"; # background
          base01 = "1b1b1b"; # panels, sidebars, line numbers
          base02 = "2a2a2a"; # selection, hover
          base03 = "666666"; # comments, disabled text (also the terminal's bright black: ~3.3:1)
          base04 = "8c8c8c"; # secondary text, status bars
          base05 = "c6c6c6"; # main text
          base06 = "e2e2e2"; # bright text, accent
          base07 = "f5f5f5"; # brightest text
          # Accents (terminal colours, syntax, diffs).
          base08 = "b37f7f"; # red: errors, removed lines
          base09 = "b39580"; # orange: numbers, constants
          base0A = "b3aa80"; # yellow: warnings, search
          base0B = "8ca88c"; # green: strings, added lines
          base0C = "80a6a6"; # cyan: regex, diff headers
          base0D = "8496ad"; # blue: functions, folders
          base0E = "a38cad"; # purple: keywords
          base0F = "7d736b"; # brown: deprecated (darker and greyer than orange, same hue)
        };

        # "An aerial view of a city at night" by Nat, free under the Unsplash License:
        # https://unsplash.com/photos/an-aerial-view-of-a-city-at-night-z1JBp4WS2Gg
        # Only the wallpaper: the colours come from the scheme above, not from the image.
        image = ../../assets/wallpaper.jpg;

        cursor = {
          package = pkgs.kdePackages.breeze;
          name = "breeze_cursors";
          size = 24;
        };

        # Same fonts as modules/system/fonts.nix; Stylix sets them as the defaults and in the apps.
        fonts = {
          serif = {
            package = pkgs.noto-fonts;
            name = "Noto Serif";
          };
          sansSerif = {
            package = pkgs.noto-fonts;
            name = "Noto Sans";
          };
          monospace = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font";
          };
          emoji = {
            package = pkgs.noto-fonts-color-emoji;
            name = "Noto Color Emoji";
          };

          # 11 pt for what you read (apps, popups, terminals); 1 pt less for window titles
          # (desktop), as in KDE's defaults, where titles are never bigger than the text.
          sizes = {
            applications = 11;
            desktop = 10;
            popups = 11;
            terminal = 11;
          };
        };

        # No GNOME desktops: skips fetching GNOME Shell and building its theme.
        targets.gnome.enable = false;
      };

      home-manager.sharedModules = [
        (
          { lib, ... }:
          {
            stylix.enableReleaseChecks = false;
            stylix.targets.gnome.enable = false;
            # River isn't used, and Stylix still sets its pre-rename options (now river-classic),
            # which prints a warning. Drop when Stylix catches up.
            stylix.targets.river.enable = false;

            # GTK 3 apps: the dark adw-gtk3 under Stylix's colours, not the light one Stylix picks.
            # The light theme writes some colours as literals that the palette can't override,
            # e.g. near-black text on message dialog buttons (virt-manager's yes/no prompts).
            gtk.theme.name = lib.mkForce "adw-gtk3-dark";
          }
        )
      ];
    };
}
