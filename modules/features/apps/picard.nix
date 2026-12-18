{
  # MusicBrainz Picard: music tagger.
  flake.modules.nixos.picard =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.picard ];
    };
}
