{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Custom installer ISO: `nix build .#iso` → result/iso/*.iso
  # Boot it (firmware in Secure Boot Setup Mode), then install remotely over SSH.
  # The other files in this folder add to the same `nixos.iso` module.
  flake.nixosConfigurations.iso = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.iso ];
  };

  flake.packages.x86_64-linux.iso = config.flake.nixosConfigurations.iso.config.system.build.isoImage;

  flake.modules.nixos.iso =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")

        nixos.locale
        nixos.nix
      ];

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
