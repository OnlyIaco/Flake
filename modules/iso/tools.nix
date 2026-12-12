{
  flake.modules.nixos.iso =
    { pkgs, ... }:
    {
      # Tools for a manual install too.
      environment.systemPackages = with pkgs; [
        age
        disko
        git
        sbctl
        sops
      ];
    };
}
