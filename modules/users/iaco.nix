{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  flake.modules.nixos.iaco =
    { config, lib, ... }:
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
        ]
        ++ lib.optional config.programs.wireshark.enable "wireshark" # capture without sudo
        ++ lib.optional config.virtualisation.libvirtd.enable "libvirtd"; # system VMs without sudo
        hashedPasswordFile = config.sops.secrets.iaco-password.path;
        # Shell: bash by default, zsh where the zsh feature is imported.

        # SSH Key for machines that import openssh
        openssh.authorizedKeys.keys = [
          "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBJW401GDvyYCMmXoroIBy7OKtdLfv5koDPaDPvlJHBuUScCLdspZU+WD2SzwCtcrvqnqMyZMJao49vd2/8hIY/JHvSuxTIcEpFJ+FsLPD/u8vJh6h1lRUwuuE500LA00mA== me@iacot.it"
        ];
      };

      home-manager.users.iaco = {
        imports = [ homeManager.iaco ];
      };
    };

  flake.modules.homeManager.iaco = {
    # Release of the first HM activation: never change it afterwards.
    home.stateVersion = "26.11";

    # Git identity, for machines that import the git feature.
    programs.git = {
      settings.user = {
        name = "Iaco";
        email = "me@iacot.it";
      };

      # Every commit and tag is signed: on machines without the private key
      # (imported by hand with `gpg --import`), committing fails on purpose.
      signing = {
        format = "openpgp";
        key = "71E8E2492EA18A8E";
        signByDefault = true;
      };
    };
  };
}
