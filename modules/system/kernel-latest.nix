{
  # Latest stable kernel instead of the NixOS default (latest LTS): newer hardware support.
  # Default only, so a host with problematic hardware can pick another one.
  flake.modules.nixos.kernel-latest =
    { lib, pkgs, ... }:
    {
      boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
    };
}
