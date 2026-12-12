{ inputs, ... }:
{
  flake.modules.nixos.boot =
    { pkgs, ... }:
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      boot = {
        loader = {
          # Replaced by Lanzaboote, which installs its own signed systemd-boot.
          systemd-boot = {
            enable = false;
          };

          # Register the boot entry in the firmware.
          efi = {
            canTouchEfiVariables = true;
          };
        };

        lanzaboote = {
          enable = true;

          # Secure Boot keys (on the encrypted root).
          pkiBundle = "/var/lib/sbctl";

          # Generations kept in the boot menu.
          configurationLimit = 10;

          # First boot (firmware in Setup Mode): generate the keys, re-sign the ESP and reboot;
          # systemd-boot then enrolls them (with Microsoft's, for option ROMs) and Secure Boot is on.
          autoGenerateKeys = {
            enable = true;
          };
          autoEnrollKeys = {
            enable = true;
            autoReboot = true;
          };
        };
      };

      # Inspect Secure Boot state and keys (`sbctl status`, `sbctl verify`).
      environment.systemPackages = [ pkgs.sbctl ];
    };
}
