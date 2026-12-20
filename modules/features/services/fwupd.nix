{
  # fwupd: firmware updates from LVFS (SSD, docks, Thunderbolt controllers, peripherals, and UEFI
  # where the vendor publishes it). Imported by hosts with real hardware (nothing to update in a VM).
  # Plasma turns it on by default too; here it doesn't depend on the desktop.
  # Discover, its graphical front end, is excluded (kde/plasma.nix): updates go through the CLI:
  #   fwupdmgr get-updates
  #   fwupdmgr update
<<<<<<< HEAD
  # A UEFI update changes PCR 7: the TPM unlock then fails once, re-bind it (README, Recovery).
=======
  # A UEFI or dbx (Secure Boot revocation list) update changes PCR 7: the TPM unlock then fails
  # once, re-bind it (README, Recovery).
>>>>>>> 62ddde9 (feat(Services): Add opt-in fwupd and bolt modules)
  flake.modules.nixos.fwupd = {
    services.fwupd = {
      enable = true;
    };
  };
}
