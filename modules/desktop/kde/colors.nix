let
  graphite = import ./_graphite.nix;
in
{
  # The Graphite colour scheme, system-wide so both the user sessions and the login screen find it.
  flake.modules.nixos.kde =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      environment.systemPackages = [
        (pkgs.writeTextDir "share/color-schemes/Graphite.colors" (
          lib.generators.toINI { } (
            graphite.scheme {
              inherit lib;
              inherit (config.lib.stylix) colors;
            }
          )
        ))
      ];
    };
}
