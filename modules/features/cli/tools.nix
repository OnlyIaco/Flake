{
  # General system tools, system-wide.
  flake.modules.nixos.tools =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        lsof # open files and ports
        pciutils # lspci
        usbutils # lsusb
        tree
      ];
    };
}
