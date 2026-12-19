{ config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Shared by every machine; imported by the workstation and server roles.
  flake.modules.nixos.base = {
    imports = [
      nixos.boot
      nixos.disko
      nixos.firmware
      nixos.home-manager
      nixos.locale
      nixos.networking
      nixos.nix
      nixos.secrets
      nixos.swap
      nixos.users

      nixos.archives
      nixos.btop
      nixos.fd
      nixos.git
      nixos.network
      nixos.nh
      nixos.ripgrep
      nixos.ssh
      nixos.tldr
      nixos.tools

      nixos.iaco
    ];
  };
}
