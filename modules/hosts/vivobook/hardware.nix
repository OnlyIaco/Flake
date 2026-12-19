{
  flake.modules.nixos.vivobook = {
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
            "ahci"
            "nvme"
            "usb_storage"
            "sd_mod"
            "rtsx_usb_sdmmc"
          ];
          boot.initrd.kernelModules = [ ];
          boot.kernelModules = [ "kvm-intel" ];
          boot.extraModulePackages = [ ];

          nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
          hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        }
      )
    ];

    # Disk partitioned by disko (layout in modules/disk).
    disko.devices.disk.main.device = "/dev/disk/by-id/nvme-WDC_PC_SN530_SDBPNPZ-256G-1002_2024C2809835";
  };
}
