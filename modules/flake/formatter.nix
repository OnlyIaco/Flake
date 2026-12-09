{
  # `nix fmt` formats the whole repository with the official nixfmt style.
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;
    };
}
