#!/bin/sh
set -eu
name="${1:?usage: dotfiles host new <name>}"
dir="${RUN_ROOT}/hosts/${name}"

if [ -e "$dir" ]; then
  echo "hosts/${name} already exists" >&2
  exit 1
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

cat > "$dir/nix/home.nix" <<'EOF'
{ config, pkgs, lib, unstable, ... }:
let
  kitsDefaults = (import ../../../kits/default-kits.nix).defaultKits;
  kitsHostState = import ./kits.nix;
  kitsEffective = lib.subtractLists kitsHostState.excludedKits (kitsDefaults ++ kitsHostState.enabledKits);
in
{
  imports = [ ../../../kits ];

  kits = lib.genAttrs kitsEffective (name: { enable = true; });

  home.username = "CHANGEME";
  home.homeDirectory = "/home/CHANGEME";
  home.stateVersion = "25.05";

  xdg.enable = true;
}
EOF

echo "Scaffolded hosts/${name}/{nix,stow}."
echo "Still needed before this host can build:"
echo "  1. On ${name} itself: nixos-generate-config --show-hardware-config > hosts/${name}/nix/hardware-configuration.nix"
echo "  2. Edit hosts/${name}/nix/home.nix: set home.username / home.homeDirectory."
echo "  3. Review hosts/${name}/nix/configuration.nix (bootloader, filesystems, desktop, etc)."
echo "  4. dotfiles host rebuild-switch, once hardware-configuration.nix exists."
