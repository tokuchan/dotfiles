export TERM="xterm-256color"
#export TERM=vt220

export EDITOR="nvim"

export GPG_TTY=$(tty)
gpg-connect-agent updatestartuptty /bye >/dev/null 2>&1
