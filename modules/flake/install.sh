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

  # nixos-anywhere needs a flake even for the kexec phase alone: .#iso is not built here.
  nixos-anywhere --flake ".#iso" --target-host "$ssh_target" --phases kexec "${na_ssh_opts[@]}"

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
  local name role disk_line disk password password2 hash state_version hw dir key_file pub

  # Questions first: nothing is written until all answers are in.
  name=$(gum input --header "New host name (lowercase letters, digits, dashes)" --placeholder "desktop")
  [[ $name =~ ^[a-z][a-z0-9-]*$ ]] || die "Invalid host name: '$name'."
  if [[ $name == iso || -e modules/hosts/$name || -e secrets/$name.yaml ]] || grep -q "&$name " .sops.yaml; then
    die "Host '$name' already exists."
  fi

  mapfile -t roles < <(find modules/roles -maxdepth 1 -name '*.nix' ! -name base.nix -printf '%f\n' | sed 's/\.nix$//' | sort)
  role=$(gum choose --header "Role of $name" "${roles[@]}")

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
      nixos.$role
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
  info "Created host $name ($role, $disk, stateVersion $state_version)."

  if [[ -f secrets/common.yaml ]]; then
    gum spin --title "Adding $name to secrets/common.yaml…" -- sops updatekeys --yes secrets/common.yaml ||
      warn "Could not re-encrypt secrets/common.yaml (needs the master key): run \`sops updatekeys secrets/common.yaml\` where it is."
  fi

  host=$name
}

mapfile -t hosts < <(
  nix eval --raw ".#nixosConfigurations" \
    --apply 'c: builtins.concatStringsSep "\n" (builtins.filter (n: n != "iso") (builtins.attrNames c))'
)

host=$(gum choose --header "Host to install" "${hosts[@]}" "$new_host_label")
[[ -n $host ]] || die "No host chosen."
if [[ $host == "$new_host_label" ]]; then
  new_host
fi
info "Host: $host"

# ─── 3. Install ───────────────────────────────────────────────────────────────

warn "Installation steps are not implemented yet: nothing was changed on $ip."
