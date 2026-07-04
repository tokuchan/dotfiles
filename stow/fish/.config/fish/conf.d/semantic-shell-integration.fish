function __last_fish_emit
    printf '\e]133;%s\a' "$argv[1]"
end

function __last_fish_preexec --on-event fish_preexec
    __last_fish_emit C
end
