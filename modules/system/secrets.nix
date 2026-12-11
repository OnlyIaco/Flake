{ inputs, ... }:
{
  flake.modules.nixos.secrets =
    { config, ... }:
    {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      sops = {
        # Each host reads its own secrets from secrets/<hostname>.yaml by default;
        # shared secrets set `sopsFile = ../../secrets/common.yaml` explicitly.
        defaultSopsFile = ../../secrets + "/${config.networking.hostName}.yaml";

        age = {
          # Dedicated per-host age key, generated beforehand and copied in at install time.
          keyFile = "/var/lib/sops-nix/key.txt";
          generateKey = false;

          # Don't derive keys from the SSH host keys (default when sshd is enabled).
          sshKeyPaths = [ ];
        };

        gnupg = {
          sshKeyPaths = [ ];
        };
      };
    };
}
