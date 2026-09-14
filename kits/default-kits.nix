{
  # Kits enabled on every host unless that host's kits.nix overrides them
  # via excludedKits. See docs/adr/0004 and CONTEXT.md ("Default Kits List").
  defaultKits = [
    "astro-nvim"
    "bash"
    "claude"
    "diffr"
    "fish"
    "fonts"
    "gdb"
    "git"
    "git-config"
    "jujitsu"
    "keychain"
    "kitty"
    "lazygit"
    "logger"
    "scripts"
    "spacemacs"
    "ssh"
    "tmux"
  ];
}
