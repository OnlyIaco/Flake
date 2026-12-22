{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.zbook = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.zbook ];
  };

  flake.modules.nixos.zbook = {
    imports = [
      nixos.workstation

      nixos.kde

      nixos.bluetooth
      nixos.bolt
      nixos.fwupd
      nixos.smartd

      nixos.tailscale
      nixos.kdeconnect
      nixos.virtualisation

      nixos.steam

      inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
      inputs.nixos-hardware.nixosModules.common-gpu-amd
      inputs.nixos-hardware.nixosModules.common-pc-laptop
      inputs.nixos-hardware.nixosModules.common-pc-laptop-ssd
    ];

    networking = {
      hostName = "zbook";
    };

    # Release of the first install: never change it afterwards.
    system.stateVersion = "26.11";
  };
}
