{ config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Shared by every ISO (iso-minimal, iso-kde): boot it with the firmware in Secure Boot
  # Setup Mode, then install remotely with `nix run .#install`.
  # ssh.nix and tools.nix add to this same `nixos.installer` module.
  flake.modules.nixos.installer = {
    imports = [
      nixos.locale
      nixos.nix
    ];

    nixpkgs.hostPlatform = "x86_64-linux";
  };
}
