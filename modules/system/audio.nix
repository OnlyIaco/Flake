{
  # Audio with PipeWire: ALSA and PulseAudio applications go through it.
  # JACK applications (pro audio): run them with the `pw-jack` wrapper from `pipewire.jack`.
  flake.modules.nixos.audio = {
    services.pulseaudio.enable = false; # replaced by PipeWire's PulseAudio server

    services.pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true; # 32-bit applications (e.g. games)
      };
      pulse.enable = true;
      wireplumber.enable = true; # session manager: devices, routing, Bluetooth audio
    };

    # Realtime priority for PipeWire: no crackles under load.
    security.rtkit.enable = true;
  };
}
