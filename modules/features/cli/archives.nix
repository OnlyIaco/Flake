{
  # Archive tools, system-wide.
  flake.modules.nixos.archives =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        _7zz # official 7-Zip (`7zz`): 7z, zip, tar… (nixpkgs strips its unfree RAR code)
        unar # `unar`/`lsar`: RAR (RAR5 too) and many more; also Ark's RAR backend
        unzip
        zip
      ];
    };
}
