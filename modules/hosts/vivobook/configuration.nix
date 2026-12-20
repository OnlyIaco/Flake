{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.vivobook = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.vivobook ];
  };

  flake.modules.nixos.vivobook = {
    imports = [
      nixos.workstation

      nixos.kde

      nixos.bluetooth
      nixos.fwupd
      nixos.smartd
    ];

    networking = {
      hostName = "vivobook";
    };

    # Release of the first install: never change it afterwards.
    system.stateVersion = "26.11";
  };
}
