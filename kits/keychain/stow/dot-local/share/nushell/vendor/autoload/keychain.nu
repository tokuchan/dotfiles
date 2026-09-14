#!/usr/bin/env nu
if $nu.is-login and $nu.is-interactive {
    let ssh_key = ($env.SSH_KEYS_TO_AUTOLOAD? | default ($env.HOME | path join ".ssh" "id_ed25519"))
    let vars = (
        bash -c $"keychain --eval --quiet '($ssh_key)' && printf '%s\\n%s\\n' \"\$SSH_AUTH_SOCK\" \"\$SSH_AGENT_PID\""
        | lines
    )
    if ($vars | length) == 2 {
        $env.SSH_AUTH_SOCK = ($vars | get 0)
        $env.SSH_AGENT_PID = ($vars | get 1)
    }
}
