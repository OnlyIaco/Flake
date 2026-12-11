{ config, ... }:
{
  flake.modules.nixos.iaco = {
    users.users.iaco = {
      isNormalUser = true;
      description = "Iaco";
      extraGroups = [
        "wheel" # sudo
        "networkmanager" # manage connections without sudo
      ];
      # Password: added with sops-nix (hashedPasswordFile).
      # Shell: bash by default, zsh where the zsh feature is imported.
    };

    home-manager.users.iaco = {
      imports = [ config.flake.modules.homeManager.iaco ];
    };
  };

  flake.modules.homeManager.iaco = {
    # Release of the first HM activation: never change it afterwards.
    home.stateVersion = "26.11";
  };
}
