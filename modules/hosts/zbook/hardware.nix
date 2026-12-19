{
  flake.modules.nixos.zbook = {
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
            "nvme"
            "xhci_pci"
            "thunderbolt"
            "usb_storage"
            "sd_mod"
          ];
          boot.initrd.kernelModules = [ ];
          boot.kernelModules = [ "kvm-amd" ];
          boot.extraModulePackages = [ ];

          nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
          hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        }
      )
    ];

    # Disk partitioned by disko (layout in modules/disk).
    disko.devices.disk.main.device = "/dev/disk/by-id/nvme-SAMSUNG_MZVL21T0HCLR-00BH1_S641NX0Y216887";
  };
}
