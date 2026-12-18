{
  # Wireshark: network protocol analyzer. The module installs dumpcap with capture capabilities,
  # usable by the `wireshark` group (users join it in their own file).
  flake.modules.nixos.wireshark =
    { pkgs, ... }:
    {
      programs.wireshark = {
        enable = true;
        package = pkgs.wireshark; # the default is wireshark-cli, without the graphical app
      };
    };
}
