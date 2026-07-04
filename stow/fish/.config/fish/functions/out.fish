function out --description 'Pipe stdin, or the previous command output, to the main clipboard'
    if isatty stdin
        set -l tmp (mktemp)
        or return 1

        if last >"$tmp"
            xclip -i -selection clipboard <"$tmp"
            set -l copy_status $status
            rm -f "$tmp"
            return $copy_status
        end

        rm -f "$tmp"
        return 1
    end

    xclip -i -selection clipboard
end
