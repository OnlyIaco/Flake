{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  # Plasma 6 ISO, mainly for recovery (installations work too): `nix build .#iso-kde` → result/iso/*.iso
  flake.nixosConfigurations.iso-kde = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.iso-kde ];
  };

  flake.packages.x86_64-linux.iso-kde =
    config.flake.nixosConfigurations.iso-kde.config.system.build.isoImage;

  flake.modules.nixos.iso-kde =
    { modulesPath, pkgs, ... }:
    {
      imports = [
        (modulesPath + "/installer/cd-dvd/installation-cd-graphical-base.nix")

        nixos.installer
      ];

      isoImage.edition = "kde";

      # Plasma 6 with automatic login (user `nixos`, passwordless sudo).
      # TODO: import the shared kde feature once it exists, instead of configuring Plasma here.
      services = {
        desktopManager.plasma6 = {
          enable = true;
          enableQt5Integration = false;
        };

        displayManager = {
          plasma-login-manager = {
            enable = true;
          };
          autoLogin = {
            enable = true;
            user = "nixos";
          };
        };

        # The locale feature only sets the console keymap.
        xserver.xkb.layout = "it";
      };
      environment.plasma6.excludePackages = [ pkgs.kdePackages.plasma-workspace-wallpapers ];

      # As much hardware as possible working out of the box (unfree firmware included).
      hardware.enableAllFirmware = true;

      # KDE Partition Manager, with its privileged helper.
      programs.partition-manager.enable = true;

      environment.systemPackages = with pkgs; [
        # Graphical.
        firefox
        gparted
        kdePackages.filelight
        kdePackages.kate

        # Data recovery.
        ddrescue
        testdisk # also photorec

        # Filesystems.
        btrfs-progs
        dosfstools
        exfatprogs
        lvm2
        ntfs3g

        # Hardware.
        dmidecode
        lshw
        pciutils
        stress-ng
        usbutils

        # Network.
        iperf3
        mtr
        nmap

        # Utilities.
        btop
        rsync
        tmux
      ];
    };
}
