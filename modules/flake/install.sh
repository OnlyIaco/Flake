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

mapfile -t hosts < <(
  nix eval --raw ".#nixosConfigurations" \
    --apply 'c: builtins.concatStringsSep "\n" (builtins.filter (n: n != "iso") (builtins.attrNames c))'
)
((${#hosts[@]} > 0)) || die "No hosts found in the flake."

host=$(gum choose --header "Host to install" "${hosts[@]}")
[[ -n $host ]] || die "No host chosen."
info "Host: $host"

# ─── 3. Install ───────────────────────────────────────────────────────────────

warn "Installation steps are not implemented yet: nothing was changed on $ip."
