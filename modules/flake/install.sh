# shellcheck shell=bash
# Interactive installer for this flake: `nix run .#install` from the repo.
# Wrapped by install.nix (writeShellApplication: strict mode + shellcheck at build time).

# ─── UI ───────────────────────────────────────────────────────────────────────

title() { gum style --border rounded --border-foreground 212 --padding "0 2" --bold "$@"; }
info() { gum log --level info "$@"; }
warn() { gum log --level warn "$@"; }
die() {
  gum log --level error "$@"
  exit 1
}

# ─── Repository ───────────────────────────────────────────────────────────────

repo=$(git rev-parse --show-toplevel 2>/dev/null) || die "Run this from inside the flake repository."
[[ -f $repo/flake.nix ]] || die "No flake.nix in $repo."
cd "$repo"

# ─── Cleanup ──────────────────────────────────────────────────────────────────

tmp=$(mktemp -d)
creating_host=0 # 1 while a new host is being written: its files are removed if the script fails
created=()      # files and directories written for the new host

cleanup() {
  if ((creating_host)); then
    warn "Host creation did not finish: removing its files."
    for path in "${created[@]}"; do
      # Guard: only ever delete what host creation can write, whatever ends up in the list.
      case $path in
        modules/hosts/[a-z]* | secrets/[a-z]*.yaml | "$HOME"/.config/sops/age/hosts/[a-z]*.txt) ;;
        *)
          warn "Not removing unexpected path: $path"
          continue
          ;;
      esac
      [[ $path != *..* ]] || continue
      git rm -rq --cached --ignore-unmatch -- "$path" >/dev/null 2>&1 || true # only for paths in the repo
      rm -rf -- "$path"
    done
    [[ -f $tmp/sops.yaml ]] && cp "$tmp/sops.yaml" .sops.yaml
  fi
  # Guard: only the directory mktemp created for this run.
  if [[ -n $tmp && -d $tmp && $tmp == "${TMPDIR:-/tmp}"/tmp.* ]]; then
    rm -rf -- "$tmp"
  fi
}
trap cleanup EXIT

# ─── SSH ──────────────────────────────────────────────────────────────────────

# Host keys are not checked: installers get new ones on every boot, and kexec changes them.
ssh_opts=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=5)
na_ssh_opts=(--ssh-option StrictHostKeyChecking=no --ssh-option UserKnownHostsFile=/dev/null)

# Run a command on the target (arguments are expanded here, on purpose).
# shellcheck disable=SC2029
target_ssh() { ssh "${ssh_opts[@]}" "$ssh_target" "$@"; }

is_installer() {
  local os_release
  os_release=$(target_ssh cat /etc/os-release 2>/dev/null) || return 1
  grep -Eq '^ID="?nixos"?$' <<<"$os_release" && grep -Eq '^VARIANT_ID="?installer"?$' <<<"$os_release"
}

# ─── 1. Target ────────────────────────────────────────────────────────────────

title "NixOS install"

ip=$(gum input --header "Target IP or hostname" --placeholder "192.168.122.50")
[[ -n $ip ]] || die "No target given."
user=$(gum input --header "SSH user on the target (root on our ISO)" --value root)
[[ -n $user ]] || die "No SSH user given."
ssh_target="$user@$ip"

gum spin --title "Connecting to $ssh_target…" -- ssh "${ssh_opts[@]}" -o BatchMode=yes "$ssh_target" true ||
  die "Cannot reach $ssh_target over SSH with your key."

arch=$(target_ssh uname -m)
[[ $arch == x86_64 ]] || die "Unsupported architecture: $arch (hosts are x86_64-linux)."

if is_installer; then
  info "Target is a NixOS installer: no kexec needed."
else
  os_name=$(target_ssh cat /etc/os-release 2>/dev/null | sed -n 's/^PRETTY_NAME="\{0,1\}\([^"]*\)"\{0,1\}$/\1/p' || true)
  warn "Target is running ${os_name:-an unknown system}, not a NixOS installer."
  gum confirm "Boot the NixOS installer on it with kexec? The running system will stop." ||
    die "Aborted."

  # nixos-anywhere needs a flake even for the kexec phase alone: .#iso-minimal is not built here.
  nixos-anywhere --flake ".#iso-minimal" --target-host "$ssh_target" --phases kexec "${na_ssh_opts[@]}"

  ssh_target="root@$ip"
  is_installer || die "The target did not come back as a NixOS installer after kexec."
  info "Target is now a NixOS installer."
fi

# ─── 2. Host ──────────────────────────────────────────────────────────────────

new_host_label="+ New host"

# Previous stable release: nixos-unstable reports the release still in development.
latest_stable() {
  local release year month
  release=$(nix eval --raw --inputs-from . nixpkgs#lib.trivial.release)
  year=${release%.*} month=${release#*.}
  if [[ $month == 05 ]]; then echo "$((10#$year - 1)).11"; else echo "$year.05"; fi
}

# Disk menu entries ("/dev/vda  40G  model"), without the installer's own boot medium and zram.
list_disks() {
  # shellcheck disable=SC2016 # expanded on the target
  target_ssh sh -s <<'EOF'
boot=$(lsblk -npo PKNAME "$(findmnt -no SOURCE /iso 2>/dev/null)" 2>/dev/null | head -n1)
lsblk -dnpo NAME,SIZE,TYPE,MODEL | awk -v boot="$boot" '$3 == "disk" && $1 != boot && $1 !~ /zram/ {
  model = ""; for (i = 4; i <= NF; i++) model = model " " $i
  printf "%s  %s %s\n", $1, $2, model
}'
EOF
}

# Stable /dev/disk/by-id path for a disk (vendor/serial name preferred), or the plain device.
stable_disk_path() {
  # shellcheck disable=SC2016 # expanded on the target
  target_ssh sh -s -- "$1" <<'EOF'
ids=$(for l in /dev/disk/by-id/*; do [ "$(readlink -f "$l")" = "$1" ] && echo "$l"; done)
best=$(echo "$ids" | grep -v -e '/wwn-' -e '/nvme-eui\.' -e '/nvme-nvme\.' | grep . | head -n1)
echo "${best:-$(echo "$ids" | grep . | head -n1)}" | grep . || echo "$1"
EOF
}

# Insert the host's key into .sops.yaml as text (yq would drop the blank lines):
# key + anchor, recipient of common.yaml, and its own rule (master + host).
sops_add_host() {
  local name=$1 pub=$2 keys_last common_last
  keys_last=$(awk '/^creation_rules:/ { exit } /^  - &/ { n = NR } END { print n }' .sops.yaml)
  common_last=$(awk '/^  - path_regex: \^secrets\/common\\\.yaml\$$/ { c = 1; next }
    c && /^  - path_regex:/ { exit } c && /^          - \*/ { n = NR } END { print n }' .sops.yaml)
  [[ -n $keys_last && -n $common_last ]] || die ".sops.yaml does not have the expected layout."

  sed -i "${common_last}a\\          - *${name}" .sops.yaml
  sed -i "${keys_last}a\\  - \\&${name} ${pub}" .sops.yaml
  printf '\n  - path_regex: ^secrets/%s\\.yaml$\n    key_groups:\n      - age:\n          - *master\n          - *%s\n' \
    "$name" "$name" >>.sops.yaml

  [[ $(yq ".creation_rules[] | select(.path_regex == \"^secrets/$name\\\\.yaml\$\") | .key_groups[0].age | length" .sops.yaml) == 2 ]] ||
    die ".sops.yaml is not valid after adding $name."
}

new_host() {
  local name role desktop choice imports disk_line disk password password2 hash state_version hw dir key_file pub

  # Questions first: nothing is written until all answers are in.
  name=$(gum input --header "New host name (lowercase letters, digits, dashes)" --placeholder "desktop")
  [[ $name =~ ^[a-z][a-z0-9-]*$ ]] || die "Invalid host name: '$name'."
  if [[ $name == iso || $name == iso-* || -e modules/hosts/$name || -e secrets/$name.yaml ]] || grep -q "&$name " .sops.yaml; then
    die "Host '$name' already exists."
  fi

  mapfile -t roles < <(find modules/roles -maxdepth 1 -name '*.nix' ! -name base.nix -printf '%f\n' | sed 's/\.nix$//' | sort)
  role=$(gum choose --header "Role of $name" "${roles[@]}")

  # Workstations get a desktop: each folder in modules/desktop is one, named like its module
  # (modules/desktop/kde → nixos.kde). Servers stay headless.
  desktop=""
  if [[ $role == workstation ]]; then
    mapfile -t desktops < <(find modules/desktop -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
    choice=$(gum choose --header "Desktop of $name" "${desktops[@]}" "none")
    [[ -n $choice ]] || die "No desktop chosen."
    if [[ $choice != none ]]; then
      [[ $(nix eval .#modules.nixos --apply "m: m ? \"$choice\"") == true ]] ||
        die "modules/desktop/$choice has no matching nixos.$choice module."
      desktop=$choice
    fi
  fi

  mapfile -t disks < <(list_disks)
  ((${#disks[@]} > 0)) || die "No disks found on the target."
  disk_line=$(gum choose --header "Disk of $name (it will be erased at install)" "${disks[@]}")
  disk=$(stable_disk_path "${disk_line%% *}")

  password=$(gum input --password --header "Password of iaco on $name")
  password2=$(gum input --password --header "Repeat the password")
  [[ -n $password && $password == "$password2" ]] || die "Passwords are empty or do not match."
  hash=$(printf '%s' "$password" | mkpasswd --method=yescrypt --stdin)
  unset password password2

  state_version=$(latest_stable)
  hw=$(target_ssh nixos-generate-config --no-filesystems --show-hardware-config |
    awk 'started || !/^(#|[[:space:]]*$)/ { started = 1; print }') # without the header comments
  [[ -n $hw ]] || die "Could not generate the hardware configuration on the target."

  # From here on, a failure removes everything written for the host.
  creating_host=1
  dir=modules/hosts/$name
  mkdir -p "$dir"
  created+=("$dir")

  # Role, then the desktop (if any) in its own group, as in hand-written hosts.
  imports="nixos.$role"
  if [[ -n $desktop ]]; then
    imports+=$'\n\n'"      nixos.$desktop"
  fi

  cat >"$dir/configuration.nix" <<EOF
{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.$name = inputs.nixpkgs.lib.nixosSystem {
    modules = [ nixos.$name ];
  };

  flake.modules.nixos.$name = {
    imports = [
      $imports
    ];

    networking = {
      hostName = "$name";
    };

    # Release of the first install: never change it afterwards.
    system.stateVersion = "$state_version";
  };
}
EOF

  cat >"$dir/hardware.nix" <<EOF
{
  flake.modules.nixos.$name = {
    imports = [
      # Generated on the target by \`nixos-generate-config --no-filesystems\` (via \`nix run .#install\`).
      # Add the matching nixos-hardware module here too, if there is one.
      (
$hw
      )
    ];

    # Disk partitioned by disko (layout in modules/disk).
    disko.devices.disk.main.device = "$disk";
  };
}
EOF

  key_file=$HOME/.config/sops/age/hosts/$name.txt
  if [[ -f $key_file ]]; then
    info "Reusing the existing age key $key_file."
  else
    mkdir -p "$(dirname "$key_file")"
    (umask 077 && age-keygen -pq -o "$key_file" 2>/dev/null)
    created+=("$key_file")
  fi
  pub=$(age-keygen -y "$key_file")

  cp .sops.yaml "$tmp/sops.yaml"
  sops_add_host "$name" "$pub"

  created+=("secrets/$name.yaml")
  # The hash goes from stdin to the encrypted file; --filename-override only picks the .sops.yaml rule.
  # shellcheck disable=SC2094
  printf "iaco-password: '%s'\n" "$hash" |
    sops encrypt --filename-override "secrets/$name.yaml" --input-type yaml --output-type yaml /dev/stdin \
      >"secrets/$name.yaml"

  gum spin --title "Formatting $dir…" -- nix fmt -- "$dir"

  # Visible to Nix without staging them: the commit stays yours.
  git add --intent-to-add "$dir" "secrets/$name.yaml"
  gum spin --show-error --title "Evaluating $name…" -- \
    nix eval --raw ".#nixosConfigurations.$name.config.system.build.toplevel.drvPath" ||
    die "The new host does not evaluate."

  creating_host=0
  info "Created host $name ($role${desktop:+, $desktop}, $disk, stateVersion $state_version)."

  if [[ -f secrets/common.yaml ]]; then
    gum spin --title "Adding $name to secrets/common.yaml…" -- sops updatekeys --yes secrets/common.yaml ||
      warn "Could not re-encrypt secrets/common.yaml (needs the master key): run \`sops updatekeys secrets/common.yaml\` where it is."
  fi

  host=$name
}

mapfile -t hosts < <(
  nix eval --raw ".#nixosConfigurations" \
    --apply 'c: builtins.concatStringsSep "\n" (builtins.filter (n: builtins.substring 0 4 n != "iso-") (builtins.attrNames c))'
)

host=$(gum choose --header "Host to install" "${hosts[@]}" "$new_host_label")
[[ -n $host ]] || die "No host chosen."
if [[ $host == "$new_host_label" ]]; then
  new_host
fi
info "Host: $host"

# ─── 3. Install ───────────────────────────────────────────────────────────────

key_file=$HOME/.config/sops/age/hosts/$host.txt
recovery_file=secrets/$host.recovery.yaml
[[ -f $key_file ]] || die "Missing the age key of $host: $key_file"

disk=$(nix eval --raw ".#nixosConfigurations.$host.config.disko.devices.disk.main.device")
luks_device=$(nix eval --raw ".#nixosConfigurations.$host.config.boot.initrd.luks.devices.cryptroot.device")
target_ssh test -b "$disk" || die "Disk $disk of $host does not exist on the target."
disk_info=$(target_ssh lsblk -dno SIZE,MODEL "$disk" | xargs)

if [[ -f $recovery_file ]]; then
  warn "$recovery_file already exists: reinstalling replaces it (the old key stops working with the old disk)."
  gum confirm "Continue and replace it?" || die "Aborted."
fi

# Last question: after the confirmation everything runs unattended.
passphrase=$(gum input --password --header "LUKS passphrase for $host (fallback unlock, keep it safe)")
passphrase2=$(gum input --password --header "Repeat the LUKS passphrase")
[[ -n $passphrase && $passphrase == "$passphrase2" ]] || die "Passphrases are empty or do not match."
unset passphrase2

title "Summary"
gum style --padding "0 2" \
  "Target   $ip" \
  "Host     $host" \
  "Disk     $disk ($disk_info)" \
  "" \
  "$(gum style --foreground 196 --bold "Everything on $disk will be erased.")"
confirmation=$(gum input --header "Type the host name ($host) to install it" --placeholder "$host")
[[ $confirmation == "$host" ]] || die "Not confirmed: nothing was changed on $ip."

# Files for nixos-anywhere. --extra-files is copied with tar *including directory modes*:
# the directories below become /, /var and /var/lib on the new system, so they must be 755.
(umask 077 && printf '%s' "$passphrase" >"$tmp/luks.key")
unset passphrase
extra=$tmp/extra
mkdir -p "$extra/var/lib/sops-nix"
chmod 755 "$extra" "$extra/var" "$extra/var/lib" "$extra/var/lib/sops-nix"
install -m 600 "$key_file" "$extra/var/lib/sops-nix/key.txt"

info "Installing $host on $ip…"
nixos-anywhere \
  --flake ".#$host" \
  --target-host "root@$ip" \
  --phases disko,install \
  --disk-encryption-keys /tmp/secret.key "$tmp/luks.key" \
  --extra-files "$extra" \
  "${na_ssh_opts[@]}"

# Recovery key: enrolled now (it needs neither the TPM nor Secure Boot), unlocking with the passphrase.
# It goes from the target straight into sops (master only): it never touches the disk in plain text.
ssh_target="root@$ip"
recovery_key=$(target_ssh systemd-cryptenroll --recovery-key --unlock-key-file=/tmp/secret.key "$luks_device" 2>/dev/null) ||
  die "Could not enroll the recovery key: the system is installed, enroll it later with systemd-cryptenroll."
[[ $recovery_key =~ ^([cbdefghijklnrtuv]{8}-){7}[cbdefghijklnrtuv]{8}$ ]] ||
  die "Unexpected recovery key format: the system is installed, check the LUKS slots before rebooting."

# The recovery key goes from stdin to the encrypted file; --filename-override only picks the .sops.yaml rule.
# shellcheck disable=SC2094
printf 'luks-recovery-key: %s\n' "$recovery_key" |
  sops encrypt --filename-override "$recovery_file" --input-type yaml --output-type yaml /dev/stdin \
    >"$recovery_file"
git add --intent-to-add "$recovery_file"

gum style --border double --border-foreground 212 --padding "1 2" \
  "Recovery key of $host (also saved encrypted in $recovery_file):" \
  "" \
  "$(gum style --bold "$recovery_key")" \
  "" \
  "Copy it to your password manager too."
unset recovery_key
gum confirm --affirmative "Saved, reboot" --negative "Saved, don't reboot" "Reboot $host now?" && reboot=1 || reboot=0

target_ssh rm -f /tmp/secret.key
if ((reboot)); then
  # The connection drops while rebooting: that is expected.
  target_ssh 'umount -R /mnt 2>/dev/null; systemctl reboot' >/dev/null 2>&1 || true
fi

title "Done"
gum style --padding "0 2" \
  "Next steps for $host:" \
  "" \
  "1. Firmware: Secure Boot in Setup Mode (keys cleared), installer medium removed." \
  "2. First boot: LUKS passphrase; Secure Boot keys are generated, then it reboots by itself." \
  "3. Second boot: the keys get enrolled, Secure Boot is on (check with: sbctl status)." \
  "4. Bind LUKS to the TPM on the machine:" \
  "   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+15:sha256=$(printf '0%.0s' {1..64}) $luks_device" \
  "5. Commit the new files (git status): at least $recovery_file."
