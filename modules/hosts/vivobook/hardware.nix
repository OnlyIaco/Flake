{ inputs, ... }:
let
  nixos-hardware = inputs.nixos-hardware;
in
{
  flake.modules.nixos.vivobook = {
    imports = [
      # No nixos-hardware profile for the X515JA: the generic ones for its parts.
      # Ice Lake (10th gen, Gen11 GPU): i915 loaded early, GuC, VA-API through intel-media-driver
      # (hardware video decoding). Not exported as a flake module, so imported by path.
      "${nixos-hardware}/common/cpu/intel/ice-lake"
      nixos-hardware.nixosModules.common-pc-laptop # power defaults (keeps Plasma's power-profiles-daemon)
      nixos-hardware.nixosModules.common-pc-laptop-ssd

      # Generated on the target by `nixos-generate-config --no-filesystems` (via `nix run .#install`).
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

    # OpenCL for Gen8–11 GPUs is the legacy runtime (the Ice Lake profile leaves the Gen12+ one).
    hardware.intelgpu.computeRuntime = "legacy";

    # Disk partitioned by disko (layout in modules/disk).
    disko.devices.disk.main.device = "/dev/disk/by-id/nvme-WDC_PC_SN530_SDBPNPZ-256G-1002_2024C2809835";
  };
}
