# Iaco's Flake

## Machines

| **Hostname** |      **Machine**     |    **Role**   |
|:------------:|:--------------------:|:-------------:|
|    `zbook`   |  HP ZBook Ultra G1A  | `workstation` |
|  `vivobook`  | Asus Vivobook X515JA | `workstation` |
|     `vm`     | QEMU Virtual Machine | `workstation` |
|     `nuc`    | Intel NUC D54250WYKH |    `server`   |

## Installation

### Prerequisites

- [`nix`](https://nixos.org/download/) with flakes enabled
- The SSH key whose public part is in `modules/iso/ssh.nix` (to log into the ISOs)
- The **master age key** needed to *edit* secrets
- Target machine: x86_64, UEFI, TPM 2.0

### 1. Build the ISO

```sh
nix build .#iso-minimal   # CLI only, for installations
nix build .#iso-kde       # Plasma 6 + recovery tools
```

The image is in `result/iso/`. To write it to a USB stick (**check the device: it gets erased**):

```sh
lsblk
sudo dd if=result/iso/<file>.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

### 2. Prepare the target machine

Secure Boot keys are generated and enrolled automatically on the first boots, which only works with the firmware in **Setup Mode**.

#### Requirements

- UEFI only (CSM / legacy boot disabled)
- TPM 2.0 enabled (emulated on `vm`)
- Secure Boot: **reset to Setup Mode** (often "Reset to Setup Mode" or "Delete Platform Key"). **Don't** use "Clear all Secure Boot keys / settings": it also drops the forbidden signatures (dbx)
- Some laptops need the firmware built-in keys kept: see `boot.lanzaboote.autoEnrollKeys.includeFirmwareBuiltinKeys`

### 3. Boot the ISO

Both ISOs log in automatically as `nixos` (passwordless `sudo`).

#### Wi-Fi

- **Minimal ISO** (text interface): `sudo nmtui`
- **KDE ISO**: use the network icon in the system tray

#### IP address

The IP to use with `nix run .#install`:

```sh
ip -br a    # the address of the connected interface (enp…/wlan…)
```

### 4. Install

From the repository on your PC:

```sh
nix run .#install
```

It asks, in order:

1. **Target**: IP and SSH user (`root` on our ISOs). On any other Linux it offers to replace it with the NixOS installer via kexec.
2. **Host**: an existing one, or **+ New host**: name, role, desktop (workstations only: a folder of `modules/desktop`, or none), disk (menu of the target's disks), password of `iaco`. Opt-in features (Bluetooth, Tailscale…) are added to `configuration.nix` by hand afterwards. It then writes `modules/hosts/<name>/`, the age key (`~/.config/sops/age/hosts/<name>.txt`), `.sops.yaml` and `secrets/<name>.yaml`.
3. **LUKS passphrase** (fallback unlock: keep it safe).
4. **Summary**: type the host name to confirm. **The disk is erased.**

Then it runs unattended: partitioning, installation, **recovery key** (shown once, saved encrypted for master only in `secrets/<host>.recovery.yaml`), and asks before rebooting.

> Copy the recovery key to your password manager when it is shown.

### 5. First boots

Remove the installer medium.

1. **1st boot**: type the LUKS passphrase. Secure Boot keys are generated, the system reboots by itself.
2. **2nd boot**: the keys are enrolled by the boot loader; type the passphrase again.
3. Check, on the machine:

   ```sh
   sudo sbctl status          # Secure Boot: enabled, Setup Mode: disabled
   ```

### 6. Bind LUKS to the TPM

Only once Secure Boot is on. The TPM key is tied to the Secure Boot state (PCR 7) and to PCR 15 still
being zero: the initrd measures the volume key into PCR 15 right after unlocking, so the key can't be
unsealed by whatever boots afterwards (e.g. from a look-alike LUKS volume swapped in by an attacker).
PCR 15 is given explicitly because on the running system it's no longer zero.

```sh
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 /dev/disk/by-partlabel/disk-main-luks
sudo systemd-cryptenroll /dev/disk/by-partlabel/disk-main-luks   # slots: password, recovery, tpm2
```

Reboot: it must reach the login screen **without** asking for the passphrase.

### 7. Commit

The script marks the new files for git (`git add -N`) but doesn't commit them:
until they are committed and pushed, the host and its recovery key exist only on this PC.

**New host**: everything in one commit.

```sh
git add modules/hosts/<host> .sops.yaml secrets/<host>.yaml secrets/<host>.recovery.yaml
git commit -m "feat(<Host>): Add <host> host"
git push
```

If the script also re-encrypted `secrets/common.yaml` (when it exists), add it too.

**Reinstalled host**: only the recovery key changes.

```sh
git add secrets/<host>.recovery.yaml
git commit -m "chore(<Host>): Replace LUKS recovery key"
git push
```

## Remote unlock (hosts without a usable TPM)

Hosts importing `nixos.remote-unlock` (e.g. `nuc`) can be unlocked over SSH: the initrd joins the tailnet
as `<host>-unlock` and asks for the LUKS passphrase on login. Its SSH host key and Tailscale key end up
readable on the unencrypted ESP, so both are dedicated to this and the key's tag can reach nothing.

### Once, in the Tailscale admin console

1. **Policy file**: a tag for the initrd nodes, reachable on port 22 only from your own devices. Make sure
   no grant has `"*"` as `src` (it includes tagged nodes too), so `tag:unlock` can't reach anything,
   and add a test so later edits can't change that:

   ```jsonc
   "tagOwners": { "tag:unlock": ["autogroup:admin"] },
   "grants": [
     {"src": ["autogroup:member"], "dst": ["tag:unlock"], "ip": ["tcp:22"]},
     // …your other grants
   ],
   "tests": [
     {"src": "tag:unlock", "deny": ["tag:server:22", "tag:relay:22", "100.64.0.1:22"]},
   ],
   ```

2. **OAuth client** (Settings → Trust credentials → Credential → OAuth): *Auth keys: Write*, tag
   `tag:unlock` (listed once the policy above is saved). Its secret, unlike an auth key, doesn't
   expire. Keep the secret (not the client ID) for the next step.

### Once, in the host's secrets (from the PC, with the master key)

Both values go into `secrets/<host>.yaml`; `sops set` reads them as JSON from stdin, so they never
appear on a command line or unencrypted in the repository:

```sh
host=<host>
json() { python3 -I -c 'import json, sys; print(json.dumps(sys.stdin.read()))'; }

# SSH host key of the initrd: generated in a temporary folder, kept only encrypted
tmp=$(mktemp -d) && ssh-keygen -q -t mldsa44-ed25519 -N "" -C "$host-unlock" -f "$tmp/key" &&
  json < "$tmp/key" | sops set --value-stdin "secrets/$host.yaml" '["initrd-ssh-host-key"]'
rm -rf "$tmp"

# The OAuth secret, as `tskey-client-…?ephemeral=true&preauthorized=true` (not echoed, not in the history)
read -rs KEY && printf '%s' "$KEY" | json | sops set --value-stdin "secrets/$host.yaml" '["initrd-tailscale-auth-key"]' && unset KEY
```

### Rebuilding

The secrets are copied into the initrd when the boot loader is installed, which `switch` does
*before* sops-nix decrypts them. So the first time, and after changing either secret, activate once
without touching the boot loader, then switch:

```sh
nh os test . && nh os switch .
```

Ordinary rebuilds need nothing special (the secrets are already decrypted from the last boot).

### Unlocking

After a reboot, from any of your devices on the tailnet:

```sh
ssh root@nuc-unlock    # asks for the LUKS passphrase, then the connection closes and the system boots
```

`nuc-unlock` leaves the tailnet as soon as the disk is unlocked. Without Tailscale, the initrd's sshd
also answers on the LAN: `ssh -o HostKeyAlias=nuc-unlock root@<LAN IP>` (the alias keeps its host key
apart from the system's, which has the same address).

## Manual install (without the script)

From the ISO, as root, with the repository cloned on it:

```sh
# LUKS passphrase, read by disko (no trailing newline)
read -rs PASS && printf '%s' "$PASS" > /tmp/secret.key && unset PASS

disko --mode destroy,format,mount --flake .#<host>   # erases the disk!

install -d -m 755 /mnt/var/lib/sops-nix
install -m 600 <host key file> /mnt/var/lib/sops-nix/key.txt

nixos-install --flake .#<host> --no-root-passwd

systemd-cryptenroll --recovery-key --unlock-key-file=/tmp/secret.key /dev/disk/by-partlabel/disk-main-luks
rm /tmp/secret.key
reboot
```

Then continue from [5. First boots](#5-first-boots), and store the recovery key yourself.

## Recovery

- **Disk won't unlock with the TPM** (e.g. after a firmware update or Secure Boot change): type the passphrase or the recovery key at the prompt, then re-bind the TPM:

  ```sh
  sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 /dev/disk/by-partlabel/disk-main-luks
  ```

- **Read a recovery key** (needs the master key):

  ```sh
  sops decrypt secrets/<host>.recovery.yaml
  ```

- **Mount the disk from an ISO**:

  ```sh
  cryptsetup open /dev/disk/by-partlabel/disk-main-luks cryptroot   # passphrase or recovery key
  mount /dev/mapper/cryptroot /mnt && mount /dev/disk/by-partlabel/disk-main-ESP /mnt/boot
  ```

  (`disko --mode mount` works too, but reads the passphrase from `/tmp/secret.key`: create it first.)

- **Lost the host's age key**: generate a new one (`age-keygen -pq`), replace it in `.sops.yaml`, run `sops updatekeys` on its files and `common.yaml`, copy it to `/var/lib/sops-nix/key.txt`.

## Reinstalling a host

Run `nix run .#install` and choose the existing host: its configuration and age key are reused, the recovery key is replaced (the old one only worked with the old disk).
