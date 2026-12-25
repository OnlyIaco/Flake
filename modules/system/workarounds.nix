{ inputs, ... }:
{
  # Temporary fixes for packages broken in the locked nixpkgs. They're added to the `nix` module,
  # which every host and ISO imports. Each one says when it can go.
  flake.modules.nixos.nix = {
    nixpkgs.overlays = [
      # unar: its dependency gnustep-base fails to build (https://github.com/NixOS/nixpkgs/issues/607173).
      # Taken from the last nixpkgs where it built, so it comes from the binary cache. Replaced as
      # an overlay, so it's also swapped where other packages use it: the KDE ISO reaches it through
      # enableAllFirmware → facetimehd-calibration → unrar-wrapper.
      # Drop it, with the nixpkgs-unar input in flake.nix, once the fix reaches nixos-unstable.
      (_final: prev: {
        unar = inputs.nixpkgs-unar.legacyPackages.${prev.stdenv.hostPlatform.system}.unar;
      })
    ];
  };
}
