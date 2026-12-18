{
  # Archive tools, system-wide.
  flake.modules.nixos.archives =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        _7zz # official 7-Zip (`7zz`): 7z, zip, tar… and also extracts RAR
        unzip
        zip
      ];
    };
}
