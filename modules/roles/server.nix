{ config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Headless machines running services.
  flake.modules.nixos.server = {
    imports = [
      nixos.base
      nixos.openssh
    ];
  };
}
