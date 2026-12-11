{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  flake.modules.nixos.iaco =
    { config, ... }:
    {
      # Hashed password from secrets/<hostname>.yaml (one password per host),
      # decrypted before users are created.
      sops.secrets.iaco-password = {
        neededForUsers = true;
      };

      users.users.iaco = {
        isNormalUser = true;
        description = "Iaco";
        extraGroups = [
          "wheel" # sudo
          "networkmanager" # manage connections without sudo
        ];
        hashedPasswordFile = config.sops.secrets.iaco-password.path;
        # Shell: bash by default, zsh where the zsh feature is imported.
      };

      home-manager.users.iaco = {
        imports = [ homeManager.iaco ];
      };
    };

  flake.modules.homeManager.iaco = {
    # Release of the first HM activation: never change it afterwards.
    home.stateVersion = "26.11";
  };
}
