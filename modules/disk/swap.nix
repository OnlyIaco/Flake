{
  flake.modules.nixos.swap = {
    # Compressed swap in RAM, used first (higher priority than the swapfile).
    zramSwap = {
      enable = true;
    };

    # 8 GiB overflow swapfile on the encrypted root, created by NixOS at boot.
    swapDevices = [
      {
        device = "/var/lib/swapfile";
        size = 8 * 1024; # MiB
      }
    ];

    # No hibernation: nothing resumes from swap, so DEs don't offer it either.
    systemd.sleep.settings.Sleep = {
      AllowHibernation = "no";
      AllowHybridSleep = "no";
      AllowSuspendThenHibernate = "no";
    };
  };
}
