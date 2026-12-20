# Not a module (import-tree skips files starting with `_`): shared by colors.nix, login.nix
# and look.nix, so the Graphite look is defined in one place.
{
  # Graphite is Breeze Dark recoloured with the Stylix palette.
  lookAndFeel = "org.kde.breezedark.desktop";

  # INI writer for KDE files. KDE nests groups as [A][B] (e.g. [Colors:Header][Inactive]):
  # the default section names would escape those brackets.
  toINI = lib: lib.generators.toINI { mkSectionName = lib.id; };

  # Colour scheme (INI sections). Started from Stylix's KDE target, then given more depth:
  # - accent: light grey (base06) instead of blue (base0D), only in Plasma (terminal and code
  #   keep their blue; GTK apps get the same grey accent in look.nix);
  # - surfaces: lists and text fields (base00) < windows, headers, tooltips (base01) < buttons
  #   (base02), so controls stand out without relying on outlines;
  # - text: secondary text and visited links dimmed (base04), links brighter (base07);
  # - hover (base04) differs from focus (base06);
  # - focused window: its title bar is lighter (base01) than unfocused ones (base00, dim title).
  scheme =
    { lib, colors }:
    let
      channels = [
        "r"
        "g"
        "b"
      ];
      rgb = name: lib.concatMapStringsSep "," (c: colors."${name}-rgb-${c}") channels;
      # The same colour at `percent` brightness: status colours stay readable on the light selection.
      rgbDimmed =
        name: percent:
        lib.concatMapStringsSep "," (
          c: toString (lib.toInt colors."${name}-rgb-${c}" * percent / 100)
        ) channels;

      text = {
        DecorationFocus = rgb "base06";
        DecorationHover = rgb "base04";
        ForegroundNormal = rgb "base05";
        ForegroundActive = rgb "base06";
        ForegroundInactive = rgb "base04";
        ForegroundLink = rgb "base07";
        ForegroundVisited = rgb "base04";
        ForegroundNegative = rgb "base08";
        ForegroundNeutral = rgb "base0A";
        ForegroundPositive = rgb "base0B";
      };
      surface =
        normal: alternate:
        text
        // {
          BackgroundNormal = rgb normal;
          BackgroundAlternate = rgb alternate;
        };

      view = surface "base00" "base01";
      window = surface "base01" "base02";
      button = surface "base02" "base02";
      headerInactive = surface "base00" "base01" // {
        ForegroundNormal = rgb "base04";
      };
      # Dark text on the light grey accent; status colours darkened to stay readable on it
      # (at full brightness they fall to ~2:1).
      selection = text // {
        BackgroundNormal = rgb "base06";
        BackgroundAlternate = rgb "base06";
        ForegroundNormal = rgb "base00";
        ForegroundActive = rgb "base00";
        ForegroundInactive = rgb "base01";
        ForegroundLink = rgb "base00";
        ForegroundVisited = rgb "base01";
        ForegroundNegative = rgbDimmed "base08" 50;
        ForegroundNeutral = rgbDimmed "base0A" 50;
        ForegroundPositive = rgbDimmed "base0B" 50;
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
      "Colors:View" = view;
      "Colors:Window" = window;
      "Colors:Button" = button;
      "Colors:Tooltip" = window;
      "Colors:Complementary" = view; # Plasma's dark areas (e.g. the lock screen)
      # Title bars and app headers: Breeze takes them from here (not from [WM]) when present.
      "Colors:Header" = window;
      "Colors:Header][Inactive" = headerInactive;
      "Colors:Selection" = selection;
      # Older apps and decorations still read [WM]: kept in step with the Header colours.
      WM = {
        activeBlend = rgb "base06";
        activeBackground = rgb "base01";
        activeForeground = rgb "base05";
        inactiveBlend = rgb "base03";
        inactiveBackground = rgb "base00";
        inactiveForeground = rgb "base04";
      };
    };
}
