{ config, ... }:
let
  homeManager = config.flake.modules.homeManager;
in
{
  # VLC: the default audio and video player.
  flake.modules.nixos.vlc =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.vlc ];

      home-manager.sharedModules = [ homeManager.vlc ];
    };

  flake.modules.homeManager.vlc =
    { lib, ... }:
    {
      # mimeapps.list has no wildcards (audio/*): the common formats are listed one by one.
      # The rest still opens in VLC, as long as no other installed app claims it.
      xdg.mimeApps = {
        enable = true;
        defaultApplications = lib.genAttrs [
          # Audio.
          "audio/aac"
          "audio/ac3"
          "audio/flac"
          "audio/m4a"
          "audio/midi"
          "audio/mp4"
          "audio/mpeg"
          "audio/mp3"
          "audio/ogg"
          "audio/opus"
          "audio/vorbis"
          "audio/wav"
          "audio/webm"
          "audio/x-aiff"
          "audio/x-ape"
          "audio/x-flac"
          "audio/x-m4a"
          "audio/x-matroska"
          "audio/x-mp3"
          "audio/x-mpegurl"
          "audio/x-ms-wma"
          "audio/x-scpls"
          "audio/x-vorbis+ogg"
          "audio/x-wav"
          "audio/x-wavpack"

          # Video.
          "video/3gpp"
          "video/avi"
          "video/mp2t"
          "video/mp4"
          "video/mpeg"
          "video/ogg"
          "video/quicktime"
          "video/webm"
          "video/x-flv"
          "video/x-m4v"
          "video/x-matroska"
          "video/x-ms-wmv"
          "video/x-msvideo"
          "video/x-ogm+ogg"
          "video/x-theora+ogg"
        ] (_: "vlc.desktop");
      };
    };
}
