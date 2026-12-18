{
  # Claude Code (unfree): imported by the single hosts that need it, not by a role.
  flake.modules.nixos.claude-code =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.claude-code ];
    };
}
