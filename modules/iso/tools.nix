{
  flake.modules.nixos.installer =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        # Installation (manual too).
        age
        disko
        git
        sbctl
        sops

        # Disks, boot and encryption diagnostics.
        cryptsetup
        efibootmgr
        nvme-cli
        smartmontools
        tpm2-tools
      ];
    };
}
