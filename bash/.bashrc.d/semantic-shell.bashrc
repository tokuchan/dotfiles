__last_bash_emit() {
    printf '\033]133;%s\007' "$1"
}

__last_bash_prompt_start() {
    __last_bash_emit A
}

__last_bash_prompt_end() {
    __last_bash_emit B
}

__last_bash_precmd() {
    local status=$?

    if [[ -n "${__last_bash_seen_prompt:-}" ]]; then
        __last_bash_emit "D;${status}"
    else
        __last_bash_seen_prompt=1
    fi

    __last_bash_at_prompt=1
}

__last_bash_preexec() {
    [[ $- == *i* ]] || return
    [[ -n "${COMP_LINE:-}" ]] && return

    if [[ "${__last_bash_at_prompt:-0}" == 1 ]]; then
        __last_bash_at_prompt=0
        __last_bash_emit C
    fi
}

if [[ $- == *i* ]]; then
    PS1="\$(__last_bash_prompt_start)${PS1}\$(__last_bash_prompt_end)"
    PROMPT_COMMAND="__last_bash_precmd;${PROMPT_COMMAND:-}"
    trap '__last_bash_preexec' DEBUG
fi
