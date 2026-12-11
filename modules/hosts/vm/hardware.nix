{
  flake.modules.nixos.vm =
    { modulesPath, ... }:
    {
      # Virtio drivers for disk, network, GPU, RNG… (the VM disk must use the VirtIO bus: /dev/vda).
      imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

      # Guest agent: lets virt-manager shut the VM down cleanly and read its IP.
      services.qemuGuest.enable = true;

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
