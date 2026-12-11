{
  flake.modules.nixos.users = {
    users = {
      # Users and passwords come only from the flake: `passwd`/`useradd` changes are reset on rebuild.
      mutableUsers = false;
    };
  };
}
