{
  # Kits enabled on every host unless that host's kits.nix overrides them
  # via excludedKits. See docs/adr/0004 and CONTEXT.md ("Default Kits List").
  defaultKits = [
    "bash"
    "claude"
    "fish"
    "fonts"
    "gdb"
    "git"
    "git-config"
    "jujitsu"
    "kitty"
    "lazygit"
    "logger"
    "scripts"
    "ssh"
    "tmux"
  ];
}
