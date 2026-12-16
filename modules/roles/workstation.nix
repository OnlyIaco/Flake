{ config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Machines used directly by a person. The DE is not part of the role: each host imports its own.
  flake.modules.nixos.workstation = {
    imports = [
      nixos.base

      nixos.kernel-latest

      nixos.zsh

      nixos.bat
      nixos.eza
      nixos.fastfetch
      nixos.fzf
      nixos.gh
      nixos.gpg
      nixos.nom
      nixos.zoxide
    ];
  };
}
