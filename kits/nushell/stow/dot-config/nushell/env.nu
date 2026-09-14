# NixOS wires ~/.nix-profile/bin, /etc/profiles/per-user/<user>/bin, and
# /run/current-system/sw/bin into PATH before any shell starts (PAM/systemd,
# shell-agnostic), so those show up here for free. ~/.local/bin and
# ~/.cargo/bin are NOT part of that -- every other shell adds them itself
# (kits/fish/stow/dot-config/fish/config.fish, kits/bash/stow/dot-bashrc.d/
# path-update.bashrc). nushell had no env.nu at all, so tools installed to
# ~/.local/bin (e.g. mempalace) were invisible once nushell became the
# default login shell.
$env.PATH = (
    $env.PATH
    | prepend [
        ($env.HOME | path join ".local" "bin")
        ($env.HOME | path join ".cargo" "bin")
        ($env.HOME | path join ".nix-profile" "bin")
    ]
    | uniq
)
