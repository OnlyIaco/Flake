{
  # Bluetooth, for hosts that have it (imported by the single host).
  flake.modules.nixos.bluetooth = {
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };
}
