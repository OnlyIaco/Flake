{
  # bolt: authorizes Thunderbolt / USB4 devices (docks, eGPUs…) before they get direct memory
  # access, and remembers the trusted ones. Imported by the single hosts with Thunderbolt ports.
  # Under Plasma, the NixOS module adds plasma-thunderbolt by itself: System Settings → Thunderbolt,
  # and a notification to authorize a new device when it's plugged in.
  flake.modules.nixos.bolt = {
    services.hardware.bolt = {
      enable = true;
    };
  };
}
