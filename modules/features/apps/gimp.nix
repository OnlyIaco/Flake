{
  # GIMP: raster image editor.
  flake.modules.nixos.gimp =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.gimp ];
    };
}
