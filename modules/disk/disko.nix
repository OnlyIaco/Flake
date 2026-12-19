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
              # Passphrase read at format time only (never ends up on the installed system):
              # copied there by the install script, or written by hand for a manual install.
              # It stays as a fallback; the recovery key (install) and the TPM (after Secure Boot)
              # are enrolled with systemd-cryptenroll.
              passwordFile = "/tmp/secret.key";
              settings = {
                # TRIM on SSDs (reveals which blocks are in use, not their content).
                allowDiscards = true;
                crypttabExtraOpts = [
                  # Try the TPM first (the systemd initrd, always on, handles it), then ask for the passphrase.
                  "tpm2-device=auto"
                  # Once unlocked, measure the volume key into PCR 15. The TPM key is enrolled with
                  # PCR 15 = 0 (README, step 6), so it only unseals before any volume is unlocked:
                  # a look-alike LUKS volume unlocked first can't boot into a system that unseals ours.
                  "tpm2-measure-pcr=yes"
                ];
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
