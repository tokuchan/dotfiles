{ config, lib, pkgs, ... }:
{
  options.kits.tmux.enable = lib.mkEnableOption "the tmux kit";

  config = lib.mkIf config.kits.tmux.enable {
    programs.tmux = {
      enable = true;
      shell = "${pkgs.fish}/bin/fish";
      terminal = "tmux-256color";
      historyLimit = 100000;
      plugins = with pkgs;
      [
        tmuxPlugins.sensible
        tmuxPlugins.catppuccin
        tmuxPlugins.vim-tmux-navigator
        tmuxPlugins.tmux-fzf
        tmuxPlugins.yank
        tmuxPlugins.pass
        tmuxPlugins.jump
        tmuxPlugins.urlview
        tmuxPlugins.resurrect
      ];
      extraConfig = ''
# Set the prefix to Control-Space
unbind C-b
set -g prefix C-s
bind C-s command-prompt
bind C-a send-prefix

# Use Spacemacs-style window split commands
bind | split-window -h -c "#{pane_current_path}"
bind / split-window -h -c "#{pane_current_path}"
bind '\' split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
unbind '"'
unbind %

# Open new windows in the same path
bind c new-window -c "#{pane-current-path}"

# Bind r to reload the tmux config
bind r source-file ~/.config/tmux/tmux.conf

# Shorten command delay
set -sg escape-time 1

# Don't let tmux rename tabs automatically
set -g allow-rename off

# Enable VI mode
set-option -g mouse on
set-window-option -g mode-keys vi
set-option -s set-clipboard on
bind-key -T copy-mode-vi v send-keys -X begin-selection
bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

# Add prefix bindings to move between panes
unbind h
bind h select-pane -L
unbind l
bind l select-pane -R
unbind k
bind k select-pane -U
unbind j
bind j select-pane -D

## Present a menu of URLs to open from the visible pane
#bind u capture-pane \;\
#  save-buffer /tmp/tmux-buffer \;\
#  split-window -l 10 "urlview /tmp/tmux-buffer"
#
## Modes
#setw -g clock-mode-colour colour5
#setw -g mode-style 'fg=colour1 bg=colour18 bold'
#
## Panes
#set -g pane-border-style 'fg=colour19 bg=colour0'
#set -g pane-active-border-style 'fg=colour9 bg=colour0'
#
# Status Bar
set -g status-position top
#set -g status-justify left
#set -g status-style 'fg=colour137 bg=colour18 dim'
#set -g status-left ""
#set -g status-right '#[fg=colour137,bg=colour19] %d/%m/%y #[fg=colour137,bg=colour8] %H:%M:%S '
#set -g status-right-length 50
#set -g status-left-length 20
#
#setw -g window-status-current-style 'fg=colour1 bg=colour19 bold'
#setw -g window-status-current-format ' #I#[fg=colour249]:#[fg=colour255]#W#[fg=colour249]#F '
#
#setw -g window-status-style 'fg=colour9 bg=colour18'
#setw -g window-status-format ' #I#[fg=colour237]:#[fg=colour250]#W#[fg=colour244]#F'
#
#setw -g window-status-bell-style 'fg=colour255 bg=colour1 bold'
#
## Messages
#set -g message-style 'fg=colour232 bg=colour16 bold'

# Number windows starting at 1
set -g base-index 1
set -g pane-base-index 1
set-window-option -g pane-base-index 1
set-option -g renumber-windows on

# Fix colors
set-option -sa terminal-overrides ",xterm*:Tc"

# Use Shift+Alt+{h,l} to navigate windows
# bind -n M-h previous-window
# bind -n M-l next-window
# unbind H
# bind H previous-window
# unbind L
# bind L next-window
# bind Left previous-window
# bind Right next-window

# Override the order of the menu items:
TMUX_FZF_ORDER="session|window|pane|command|keybinding|process|clipboard"
# Set up a custom tmux-fzf menu of commands:
#"menu-entry\necho command to run\n"
TMUX_FZF_MENU=\
"sgr\nsgr\n"\
"tmux-fzf-url\necho 'https://github.com/sainnhe/tmux-fzf'\n"

# Set up pane and window splits that make sense to me.
unbind s
bind s split-pane -c '#{pane_current_path}'
unbind v
bind v split-pane -h -c '#{pane_current_path}'
unbind t
bind t new-window -c '#{pane_current_path}'
unbind d
bind d kill-pane
      '';
    };
  };
}
