{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # QEMU/KVM test machine (virt-manager, OVMF with Secure Boot, swtpm),
  # installed like a real host to try changes before deploying them.
  flake.nixosConfigurations.vm = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.vm ];
  };

  flake.modules.nixos.vm = {
    imports = [
      nixos.workstation
      nixos.openssh

      nixos.claude-code
    ];

    networking = {
      hostName = "vm";
    };

    # Release of the first install: never change it afterwards.
    system.stateVersion = "26.11";
  };
}
