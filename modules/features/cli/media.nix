{
  # Audio, video and image tools.
  flake.modules.nixos.media =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        ffmpeg
        imagemagick
        yt-dlp
      ];
    };
}
