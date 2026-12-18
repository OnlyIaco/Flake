{
  # KeePassXC: password manager. No browser or SSH agent integration, so nothing to configure:
  # its settings stay editable from the app.
  flake.modules.nixos.keepassxc =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.keepassxc ];
    };
}
