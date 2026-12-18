{
  # QEMU/KVM virtual machines through libvirt, managed with virt-manager (which connects to
  # qemu:///system by itself). Imported by the single hosts that need it.
  flake.modules.nixos.virtualisation =
    { pkgs, ... }:
    {
      virtualisation.libvirtd = {
        enable = true;

        qemu = {
          package = pkgs.qemu_kvm; # this machine's architecture only, instead of every one
          vhostUserPackages = with pkgs; [ virtiofsd ]; # required for shared folders
          swtpm.enable = true; # emulated TPM (OVMF with Secure Boot is available by default)
        };
      };

      programs.virt-manager.enable = true;

      # Pass USB devices (e.g. sticks with an ISO) into VMs; installs a small setuid helper.
      virtualisation.spiceUSBRedirection.enable = true;

      # With every port closed, VMs on libvirt's NAT network get no address: in nftables a packet
      # dropped by any chain is dropped, whatever libvirt's own rules allow. DHCP and DNS are
      # opened on the virtual bridge only, which the real network never reaches.
      networking.firewall.interfaces.virbr0 = {
        allowedUDPPorts = [
          53 # DNS
          67 # DHCP
        ];
        allowedTCPPorts = [ 53 ];
      };
    };
}
