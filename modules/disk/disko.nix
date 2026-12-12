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
