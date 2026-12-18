{
  # KDE's own utilities, next to the ones Plasma already installs (Dolphin, Ark, Okular…):
  # another desktop would bring its own equivalents, so they live here and not in the shared apps.
  flake.modules.nixos.kde =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs.kdePackages; [
        isoimagewriter # writes ISOs to USB sticks (only lists removable drives)
        kcalc
        krdc # remote desktop client (RDP, VNC)
      ];

      # KDE Partition Manager, with its privileged helper.
      programs.partition-manager.enable = true;
    };
}
