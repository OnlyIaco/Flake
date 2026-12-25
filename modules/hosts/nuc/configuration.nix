{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.nuc = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.nuc ];
  };

  flake.modules.nixos.nuc =
    { lib, ... }:
    {
      imports = [
        nixos.server

        nixos.remote-unlock

        nixos.tailscale
      ];

      networking = {
        hostName = "nuc";
      };

      # No TPM: the NUC's Intel PTT (Haswell) is an early TPM 2.0 without TPM2_TestParms, which
      # systemd requires ("not usable … AES-128-CFB missing?"), so README step 6 can't work here.
      # Its TPM units would only fail at every boot; the disk is unlocked by passphrase, locally
      # or remotely (remote-unlock).
      systemd.tpm2.enable = false;
      boot.initrd.systemd.tpm2.enable = false;
      # The shared layout (modules/disk) asks for TPM unlock and measurement: nothing to do here.
      disko.devices.disk.main.content.partitions.luks.content.settings.crypttabExtraOpts =
        lib.mkForce
          [ ];

      # Release of the first install: never change it afterwards.
      system.stateVersion = "26.11";
    };
}
