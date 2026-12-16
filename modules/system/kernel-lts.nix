{
  # Latest LTS kernel (the NixOS default, made explicit): only fixes, supported for years.
  # Default only, so a host with problematic hardware can pick another one.
  flake.modules.nixos.kernel-lts =
    { lib, pkgs, ... }:
    {
      boot.kernelPackages = lib.mkDefault pkgs.linuxPackages;
    };
}
