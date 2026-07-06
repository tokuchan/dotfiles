{ lib, writeShellApplication, pinentry-gtk2 }:

# gpg-agent only passes `--display` to the pinentry program when it has an
# X display to offer (regular local session). Over SSH/mosh there's no
# display, so no `--display` is passed and gpg-agent wires the curses
# pinentry's stdio to the tracked tty directly instead.
#
# Long-running tmux panes can go stale: a pane created in a local GUI
# session keeps DISPLAY set even after you mosh/ssh into it, so gpg-agent
# still thinks a display is available. Set PINENTRY_USER_DATA=USE_CURSES
# in such a session to force the terminal prompt regardless of --display.
# (PINENTRY_USER_DATA is read by gpg from the calling shell's environment
# and forwarded through gpg-agent to the pinentry process, same as DISPLAY.)
writeShellApplication {
  name = "pinentry-auto";
  runtimeInputs = [ pinentry-gtk2 ];
  text = ''
    case "''${PINENTRY_USER_DATA:-}" in
      *USE_CURSES*) exec pinentry-curses "$@" ;;
    esac

    for arg in "$@"; do
      if [ "$arg" = "--display" ]; then
        exec pinentry-gtk-2 "$@"
      fi
    done
    exec pinentry-curses "$@"
  '';

  meta = with lib; {
    description = "Pinentry wrapper: GUI when a display is available, terminal otherwise (SSH/mosh), overridable via PINENTRY_USER_DATA=USE_CURSES";
    platforms = platforms.linux;
  };
}
