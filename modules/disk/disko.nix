{ inputs, ... }:
{
  # GPT disk: 1G ESP (/boot) + LUKS (TPM unlock) containing ext4 (/).
  # Each host must set `disko.devices.disk.main.device` (there is no default on purpose).
  flake.modules.nixos.disko = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.main = {
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              # Only root can read the ESP (boot entries, random seed).
              mountOptions = [ "umask=0077" ];
            };
          };

          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              # The passphrase is asked interactively at install time and kept as a fallback;
              # the TPM and a recovery key are enrolled after install with systemd-cryptenroll.
              settings = {
                # TRIM on SSDs (reveals which blocks are in use, not their content).
                allowDiscards = true;
                # Try the TPM first (the systemd initrd, always on, handles it), then ask for the passphrase.
                crypttabExtraOpts = [ "tpm2-device=auto" ];
              };
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };
  };
}
