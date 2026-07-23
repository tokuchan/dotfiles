#!/usr/bin/env nu
# pinkick — kick ssh-agent / gpg-agent so pinentry pops up.
# Signs empty local data; touches no network.
#
# Env vars (all optional):
#   PINKICK_SSH_KEY   path to ssh public key   (default: ~/.ssh/id_ed25519.pub)
#   PINKICK_GPG_KEY   gpg --local-user id      (default: gpg's own default key)
#   PINKICK_PASS_SSH  pass(1) entry for ssh key passphrase
#   PINKICK_PASS_GPG  pass(1) entry for gpg key passphrase

def kick-gpg [key: string, pass_entry: string] {
    let args = if $key != "" { [--local-user, $key] } else { [] }
    if $pass_entry != "" {
        (pass show $pass_entry | lines | first) |
            gpg --batch --pinentry-mode loopback --passphrase-fd 0 ...$args --output /dev/null --sign /dev/null
    } else {
        gpg ...$args --output /dev/null --sign /dev/null
    }
}

# Real (loopback) auth attempt — the only reliable way to make an agent
# actually sign, since ssh-keygen -Y sign bypasses agents like gpg-agent's
# ssh support. Must log in as a user this key is actually authorized for:
# OpenSSH's pubkey auth does an unsigned "would this key work" probe before
# ever asking the agent for a real signature, so a bogus/unauthorized user
# (e.g. the old "pinkick-nobody") gets rejected at the probe and the agent
# is never called — no pinentry, nothing cached. Logging in as ourselves
# means the key is already in our own authorized_keys, so the probe
# succeeds, ssh asks the agent to sign for real, and auth completes
# (it just immediately runs "exit").
def kick-ssh [key: string, pass_entry: string, host: string, port: int] {
    let opts = [
        -o, "BatchMode=no"
        -o, "StrictHostKeyChecking=no"
        -o, "UserKnownHostsFile=/dev/null"
        -o, "PasswordAuthentication=no"
        -o, "KbdInteractiveAuthentication=no"
        -o, "PubkeyAuthentication=yes"
        -o, "IdentitiesOnly=yes"
        -o, "ConnectTimeout=3"
        -i, $key
        -p, ($port | into string)
        $"($env.USER)@($host)"
        "exit"
    ]

    if $pass_entry != "" {
        let askpass = (mktemp --tmpdir)
        chmod 700 $askpass
        $"#!/bin/sh\npass show '($pass_entry)' | head -n1\n" | save -f $askpass
        with-env {SSH_ASKPASS: $askpass, SSH_ASKPASS_REQUIRE: "force"} {
            do { ^ssh ...$opts } | complete | ignore
        }
        rm -f $askpass
    } else {
        do { ^ssh ...$opts } | complete | ignore
    }
}

# Main entry point.
export def pinkick [
    --ssh                  # kick ssh-agent only
    --gpg                  # kick gpg-agent only
    --ssh-key: string      # ssh public key path (overrides PINKICK_SSH_KEY)
    --gpg-key: string      # gpg local-user id    (overrides PINKICK_GPG_KEY)
    --pass-ssh: string     # pass entry: ssh key passphrase
    --pass-gpg: string     # pass entry: gpg key passphrase
    --ssh-host: string     # loopback host to attempt auth against
    --ssh-port: int        # port for that host
] {
    let do_ssh = not $gpg
    let do_gpg = not $ssh

    let ssh_key = ($ssh_key | default ($env.PINKICK_SSH_KEY? | default $"($env.HOME)/.ssh/id_ed25519.pub"))
    let gpg_key = ($gpg_key | default ($env.PINKICK_GPG_KEY? | default ""))
    let pass_ssh = ($pass_ssh | default ($env.PINKICK_PASS_SSH? | default ""))
    let pass_gpg = ($pass_gpg | default ($env.PINKICK_PASS_GPG? | default ""))
    let ssh_host = ($ssh_host | default ($env.PINKICK_SSH_HOST? | default "127.0.0.1"))
    let ssh_port = ($ssh_port | default (($env.PINKICK_SSH_PORT? | default "22") | into int))

    if $do_ssh { kick-ssh $ssh_key $pass_ssh $ssh_host $ssh_port }
    if $do_gpg { kick-gpg $gpg_key $pass_gpg }
}
