# Not a module (import-tree skips files starting with `_`): shared by colors.nix, login.nix
# and look.nix, so the Graphite look is defined in one place.
{
  # Graphite is Breeze Dark recoloured with the Stylix palette.
  lookAndFeel = "org.kde.breezedark.desktop";

  # Colour scheme (INI sections). Same mapping as Stylix's KDE target, except the accent:
  # light grey (base06) instead of blue (base0D), only in Plasma (terminal and code keep their blue).
  scheme =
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
}
