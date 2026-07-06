#!/bin/sh
set -eu

name=""
mode=""
for arg in "$@"; do
  case "$arg" in
    --home-manager) mode="home-manager" ;;
    --minimal) mode="minimal" ;;
    -*) echo "unknown flag: $arg" >&2; exit 1 ;;
    *) name="$arg" ;;
  esac
done

if [ -z "$name" ]; then
  name="$("${RUN_ROOT}/dotfiles" host name)"
fi

dir="${RUN_ROOT}/hosts/${name}"

if [ -e "$dir" ]; then
  echo "hosts/${name} already exists" >&2
  exit 1
fi

is_nixos=false
if [ -e /etc/NIXOS ] || command -v nixos-rebuild >/dev/null 2>&1; then
  is_nixos=true
fi

if [ "$is_nixos" = true ]; then
  mode="nixos"
elif [ -z "$mode" ]; then
  if ! command -v nix >/dev/null 2>&1; then
    echo "No 'nix' found on PATH -- scaffolding a minimal host. Install Nix" >&2
    echo "(and optionally home-manager) before 'dotfiles kit install' can do" >&2
    echo "more than Kit Container/stow on this host." >&2
    mode="minimal"
  elif [ -t 0 ]; then
    printf 'Not NixOS. Set up home-manager (declarative) on this host? [y/N] '
    read -r answer
    case "$answer" in
      y|Y|yes|Yes) mode="home-manager" ;;
      *) mode="minimal" ;;
    esac
  else
    echo "Not NixOS and no --home-manager/--minimal given on a non-interactive" >&2
    echo "run -- defaulting to minimal. Pass --home-manager to scaffold" >&2
    echo "home.nix instead." >&2
    mode="minimal"
  fi
fi

mkdir -p "$dir/nix" "$dir/stow"

cat > "$dir/nix/kits.nix" <<'EOF'
{
  # Per-host Kit overrides (CONTEXT.md: "Kit State File"). The only file
  # `dotfiles kit install|remove` writes to.
  enabledKits = [ ];
  excludedKits = [ ];
}
EOF

write_home_nix() {
  cat > "$dir/nix/home.nix" <<EOF
{ config, pkgs, lib, unstable, ... }:
let
  kitsDefaults = (import ../../../kits/default-kits.nix).defaultKits;
  kitsHostState = import ./kits.nix;
  kitsEffective = lib.subtractLists kitsHostState.excludedKits (kitsDefaults ++ kitsHostState.enabledKits);
in
{
  imports = [ ../../../kits ];

  kits = lib.genAttrs kitsEffective (name: { enable = true; });

  home.username = "${USER:-CHANGEME}";
  home.homeDirectory = "${HOME:-/home/CHANGEME}";
  home.stateVersion = "25.05";

  xdg.enable = true;
}
EOF
}

case "$mode" in
  nixos)
    cat > "$dir/nix/configuration.nix" <<EOF
# Edit this file for ${name}'s system-level configuration. See
# nixos-help(1) and the NixOS manual.
{ config, pkgs, lib, home-manager, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "${name}";

  system.stateVersion = "25.11"; # Did you read the comment?
}
EOF
    write_home_nix
    echo "Scaffolded hosts/${name}/{nix,stow} as a NixOS Host."
    echo "Still needed before this host can build:"
    echo "  1. On ${name} itself: nixos-generate-config --show-hardware-config > hosts/${name}/nix/hardware-configuration.nix"
    echo "  2. Edit hosts/${name}/nix/home.nix: check home.username/home.homeDirectory."
    echo "  3. Review hosts/${name}/nix/configuration.nix (bootloader, filesystems, desktop, etc)."
    echo "  4. dotfiles host rebuild-switch, once hardware-configuration.nix exists."
    ;;
  home-manager)
    write_home_nix
    echo "Scaffolded hosts/${name}/{nix,stow} as a Home-Manager Host."
    echo "Still needed:"
    echo "  1. Edit hosts/${name}/nix/home.nix: check home.username/home.homeDirectory."
    echo "  2. dotfiles host rebuild-switch (runs 'home-manager switch' for this host)."
    ;;
  minimal)
    echo "Scaffolded hosts/${name}/{nix,stow} as a minimal host (kits.nix only)."
    echo "No home.nix/configuration.nix -- this host has no flake output to"
    echo "rebuild. 'dotfiles kit install <name>' will use whichever of"
    echo "nix profile install / nix-env / a container is available here."
    ;;
esac
