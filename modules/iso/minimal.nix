{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # CLI-only ISO, mainly for installations: `nix build .#iso-minimal` → result/iso/*.iso
  flake.nixosConfigurations.iso-minimal = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.iso-minimal ];
  };

  flake.packages.x86_64-linux.iso-minimal =
    config.flake.nixosConfigurations.iso-minimal.config.system.build.isoImage;

  flake.modules.nixos.iso-minimal =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")

        nixos.installer
      ];
    };
}
