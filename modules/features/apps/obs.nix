{
  # OBS Studio: recording and streaming (screen capture through PipeWire).
  # No virtual camera: it needs the out-of-tree v4l2loopback module, fragile on the latest kernel.
  flake.modules.nixos.obs = {
    programs.obs-studio = {
      enable = true;
    };
  };
}
