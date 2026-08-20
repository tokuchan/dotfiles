{
  # Per-host Kit overrides (CONTEXT.md: "Kit State File"). This is the only
  # file `dotfiles kit install|remove` writes to.
  #   enabledKits  -- Kits to add on top of the Default Kits List
  #   excludedKits -- Default Kits to turn off for this host only
  enabledKits = [ "diffr" "lazygit" "kitty" "jujitsu" "git-config" "git" "gdb" "fonts" "fish" "claude" "bash" "astro-nvim" "rclone" "nushell" "streamdeck" ];
  excludedKits = [ ];
}
