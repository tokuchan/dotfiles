if status is-login
    and status is-interactive
    if not set -q SSH_KEYS_TO_AUTOLOAD
        set -f SSH_KEYS_TO_AUTOLOAD ~/.ssh/id_ed25519
    end
    keychain --eval $SSH_KEYS_TO_AUTOLOAD | source
end
