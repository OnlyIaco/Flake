{ inputs, ... }:
{
  flake.modules.nixos.home-manager = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      # Use the system nixpkgs (and its config, e.g. allowUnfree) instead of a separate instance.
      useGlobalPkgs = true;

      # Install user packages into /etc/profiles/per-user/<user>.
      useUserPackages = true;

      # Move files in the way of HM (e.g. a hand-written .zshrc) to <file>.backup instead of failing activation.
      backupFileExtension = "backup";

      # If <file>.backup already exists from an earlier conflict, replace it (with a warning) instead of failing.
      overwriteBackup = true;
    };
  };
}
