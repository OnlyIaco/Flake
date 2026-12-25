{
  flake.modules.nixos.nuc = {
    imports = [
      # Generated on the target by `nixos-generate-config --no-filesystems` (via `nix run .#install`).
      # Add the matching nixos-hardware module here too, if there is one.
      (
        {
          config,
          lib,
          pkgs,
          modulesPath,
          ...
        }:

        {
          imports = [
            (modulesPath + "/installer/scan/not-detected.nix")
          ];

          boot.initrd.availableKernelModules = [
            "xhci_pci"
            "ehci_pci"
            "ahci"
            "usbhid"
            "usb_storage"
            "sd_mod"
          ];
          boot.initrd.kernelModules = [ ];
          boot.kernelModules = [ "kvm-intel" ];
          boot.extraModulePackages = [ ];

          nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
          hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        }
      )
    ];

    # Ethernet (Intel I218-V) in the initrd too, for remote unlock.
    boot.initrd.availableKernelModules = [ "e1000e" ];

    # Disk partitioned by disko (layout in modules/disk).
    disko.devices.disk.main.device = "/dev/disk/by-id/ata-Samsung_SSD_840_PRO_Series_S1ATNEAD534070M";
  };
}
