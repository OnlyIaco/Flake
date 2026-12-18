{
  # osu!lazer: imported by the single hosts that need it, not by a role or a desktop.
  # The -bin (official AppImage) build: builds from source can't submit scores or play multiplayer.
  flake.modules.nixos.osu =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.osu-lazer-bin ];
    };
}
