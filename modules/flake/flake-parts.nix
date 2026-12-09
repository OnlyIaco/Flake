{ inputs, ... }:
{
  # Provides the `flake.modules.<class>.<name>` option used by every
  # feature, role and host to declare its NixOS / Home Manager modules.
  imports = [ inputs.flake-parts.flakeModules.modules ];

  systems = [ "x86_64-linux" ];
}
