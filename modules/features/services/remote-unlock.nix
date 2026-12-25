{
  # Unlock the encrypted disk over SSH, for machines that reboot unattended without a usable TPM.
  # The initrd joins the tailnet as `<host>-unlock` and starts sshd; `ssh root@<host>-unlock`
  # asks for the LUKS passphrase and boot goes on. sshd is also reachable on the LAN, as a fallback.
  # Imported by the single hosts that need it. Setup (Tailscale tag, key, files): README, "Remote unlock".
  #
  # Two secrets from secrets/<host>.yaml are copied into the initrd at every rebuild:
  #   initrd-ssh-host-key         SSH host key of the initrd, used only here
  #   initrd-tailscale-auth-key   Tailscale key the initrd joins with
  # The copy happens when the boot loader is installed, which `switch` does *before* sops-nix
  # decrypts: the first time (or after changing one), run `nixos-rebuild test`, then `switch`.
  # Both end up readable on the unencrypted ESP: anyone holding the disk can read them. Hence a host
  # key that isn't the system's, and a Tailscale key for a tag that can reach nothing.
  flake.modules.nixos.remote-unlock =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      hostName = "${config.networking.hostName}-unlock";
      socket = "/run/tailscale/tailscaled.sock";

      # Tailscale's static binary alone (46 MiB) instead of the package (177 MiB): the package wraps it
      # with iptables, iproute2, bash… for kernel networking, which userspace networking doesn't use.
      # The binary is both the daemon and, when called as `tailscale`, the CLI.
      tailscale = pkgs.runCommand "tailscale-initrd" { } ''
        mkdir -p $out/bin
        cp ${pkgs.tailscale}/bin/.tailscaled-wrapped $out/bin/tailscaled
        ln -s tailscaled $out/bin/tailscale
      '';
    in
    {
      # Decrypted at activation into /run/secrets/<name>. Keep sops-nix's default location: the
      # initrd's secrets are copied with `cp -a`, which would copy a custom `path` (a symlink into
      # /run/secrets.d/<n>) as a dangling symlink instead of the key.
      sops.secrets = {
        initrd-ssh-host-key = { };
        initrd-tailscale-auth-key = { };
      };

      boot.initrd = {
        # Wired network with DHCP (the NIC's driver is in each host's hardware.nix). Torn down before
        # the system starts, so NetworkManager takes over a clean interface.
        network = {
          enable = true;
          flushBeforeStage2 = true;

          ssh = {
            enable = true;
            port = 22; # the initrd has its own Tailscale name, so no clash with the system's host key
            # The host key is placed below instead: `hostKeys` keeps a key at the same path inside
            # the initrd, and /run/secrets there would carry over into the system (systemd keeps
            # /run across the switch), where it would stand in sops-nix's way.
            ignoreEmptyHostKeys = true;
            extraConfig = "HostKey /etc/ssh/ssh_host_ed25519_key";
            authorizedKeys = config.users.users.iaco.openssh.authorizedKeys.keys;
          };
        };

        # Copied in when the boot loader is installed (they stay out of the Nix store), from where
        # sops-nix decrypted them to where the initrd uses them.
        secrets = {
          "/etc/ssh/ssh_host_ed25519_key" = config.sops.secrets.initrd-ssh-host-key.path;
          "/etc/tailscale/auth-key" = config.sops.secrets.initrd-tailscale-auth-key.path;
        };

        systemd = {
          network = {
            enable = true;
            networks."10-wired" = {
              matchConfig.Type = "ether";
              networkConfig.DHCP = "yes";
            };
          };

          # Logging in asks for the passphrase straight away, and the session ends once it's typed.
          users.root.shell = "/bin/systemd-tty-ask-password-agent";

          # sshd refuses a host key others can read (what `hostKeys` would do for us).
          services.sshd.preStart = "/bin/chmod 0600 /etc/ssh/ssh_host_ed25519_key";

          storePaths = [ tailscale ];
          # TLS roots for Tailscale's control server (DNS comes from resolved, on with initrd networkd).
          contents."/etc/ssl/certs/ca-certificates.crt".source = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";

          services.tailscaled = {
            description = "Tailscale (initrd, for remote unlock)";
            wantedBy = [ "initrd.target" ];
            # Only once the NIC has an address: with an OAuth secret, `tailscale up` first asks
            # Tailscale's API for a key and fails at once, without retrying, if DNS can't resolve yet.
            wants = [ "network-online.target" ];
            after = [
              "network-online.target"
              "initrd-nixos-copy-secrets.service"
            ];
            before = [ "shutdown.target" ];
            conflicts = [ "shutdown.target" ];
            unitConfig.DefaultDependencies = false;
            serviceConfig = {
              RuntimeDirectory = "tailscale";
              # Userspace networking: no TUN device or firewall rules; connections to the node's
              # Tailscale address are passed to local services (sshd). `mem:` keeps no state, so it
              # joins as an ephemeral node on every boot.
              ExecStart = "${tailscale}/bin/tailscaled --state=mem: --statedir=/run/tailscale --socket=${socket} --tun=userspace-networking";
              # Then waits for the control server, however long it takes (on failure: Restart below).
              ExecStartPost = lib.concatStringsSep " " [
                "${tailscale}/bin/tailscale --socket=${socket} up"
                "--auth-key=file:/etc/tailscale/auth-key"
                "--hostname=${hostName}"
                "--advertise-tags=tag:unlock"
                "--accept-dns=false"
              ];
              TimeoutStartSec = "infinity";
              # Leaving the initrd (disk unlocked): remove the node now, rather than when Tailscale
              # notices it's gone, so the next boot gets `<host>-unlock` again and not `-1`.
              ExecStop = "${tailscale}/bin/tailscale --socket=${socket} logout";
              Restart = "on-failure";
              RestartSec = 5;
            };
          };
        };
      };
    };
}
