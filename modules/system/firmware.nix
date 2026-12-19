{
  # Redistributable firmware (linux-firmware & co.): CPU microcode (the generated hardware
  # config enables its updates from this option), GPU, Wi-Fi and Bluetooth chips.
  # Unneeded in a VM, essential on real hardware.
  flake.modules.nixos.firmware = {
    hardware.enableRedistributableFirmware = true;

    # Wi-Fi regulatory database (allowed channels and power per country). Already implied by
    # the option above: explicit so it stays on regardless.
    hardware.wirelessRegulatoryDatabase = true;
  };
}
