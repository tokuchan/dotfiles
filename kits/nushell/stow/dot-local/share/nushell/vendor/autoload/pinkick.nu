#!/usr/bin/env nu
# pinkick kicks ssh-agent or gpg-agent. This makes pinentry ask for
# your passphrase right now. pinkick signs empty local data. pinkick
# does not touch the network for gpg. pinkick makes one throwaway
# loopback SSH connection for ssh-agent, then closes it.
#
# gpg-agent picks a GUI pinentry or a terminal pinentry. gpg-agent
# picks the GUI pinentry when it thinks a display is available. A
# stale cached display can fool gpg-agent into this choice, even over
# plain SSH, where no display exists. The GUI window then never
# appears on your screen, and pinkick hangs.
#
# Two flags fix this. Each flag fixes a different part of the problem:
#
#   --terminal (-t)  Asks pinentry to use the terminal for this one
#                     kick. This is a request only. gpg-agent may
#                     already have a stale display cached from an
#                     earlier session. A stale cached display wins
#                     over this request, confirmed against GnuPG
#                     2.4.9 -- --terminal alone does not fix that case.
#
#   --force (-f)      Kills gpg-agent first. gpg-agent restarts with a
#                     clean cache, confirmed to actually change which
#                     pinentry runs. This also drops every cached
#                     unlock on this machine, not just this session --
#                     any other program sharing this agent needs to
#                     unlock again after its next request.
#
# Use both flags together for a real guarantee: --force clears the
# stale cache, and --terminal then asks for the terminal pinentry
# against that now-clean state, so no stray display value can creep
# back in from the restarted agent's own environment.
#
# Env vars, all optional:
#   PINKICK_SSH_KEY    Path to your ssh public key.
#                       Defaults to ~/.ssh/id_ed25519.pub.
#   PINKICK_GPG_KEY     gpg --local-user id.
#                       Defaults to gpg's own default key.
#   PINKICK_PASS_SSH    pass(1) entry for your ssh key passphrase.
#   PINKICK_PASS_GPG    pass(1) entry for your gpg key passphrase.
#   PINKICK_FORCE       Default for --force. Set this to any
#                       non-empty value to force by default.
#                       --force and --no-force each override this.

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

# Restarts gpg-agent. gpg-agent restarts on the next request, and
# reads GPG_TTY/DISPLAY fresh at that point -- the only way confirmed
# to actually clear a stale cached display (updatestartuptty alone
# does not override an already-cached value, confirmed against GnuPG
# 2.4.9). This drops every cached unlock on this machine, not just
# this session.
def restart-agent [] {
    ^gpgconf --kill gpg-agent | complete | ignore
}

# Pushes a best-effort request for the terminal pinentry, then runs
# `body`. A stale cached display in an already-running gpg-agent wins
# over this request -- combine --terminal with --force for a real
# guarantee (see this file's own header comment).
def with-terminal-pinentry [body: closure] {
    with-env {DISPLAY: "", PINENTRY_USER_DATA: "USE_CURSES"} {
        ^gpg-connect-agent updatestartuptty /bye | ignore
        do $body
    }
}

# Kick ssh-agent or gpg-agent, so pinentry asks for your passphrase now.
export def pinkick [
    --ssh                  # Kick ssh-agent only. Skip gpg-agent.
    --gpg                  # Kick gpg-agent only. Skip ssh-agent.
    --terminal (-t)        # Ask for the terminal pinentry. A stale cached display can still win. Combine with --force for a guarantee.
    --force (-f)           # Kill gpg-agent first, so it restarts clean. Drops every cached unlock on this machine. Overrides PINKICK_FORCE.
    --no-force (-F)        # Do not kill gpg-agent. Overrides PINKICK_FORCE.
    --ssh-key: string      # Path to your ssh public key. Overrides PINKICK_SSH_KEY.
    --gpg-key: string      # gpg --local-user id. Overrides PINKICK_GPG_KEY.
    --pass-ssh: string     # pass(1) entry for your ssh key passphrase.
    --pass-gpg: string     # pass(1) entry for your gpg key passphrase.
    --ssh-host: string     # Loopback host for the throwaway ssh attempt.
    --ssh-port: int        # Port for that host.
] {
    let do_ssh = not $gpg
    let do_gpg = not $ssh
    let do_force = if $no_force { false } else if $force { true } else { ($env.PINKICK_FORCE? | default "") != "" }

    let ssh_key = ($ssh_key | default ($env.PINKICK_SSH_KEY? | default $"($env.HOME)/.ssh/id_ed25519.pub"))
    let gpg_key = ($gpg_key | default ($env.PINKICK_GPG_KEY? | default ""))
    let pass_ssh = ($pass_ssh | default ($env.PINKICK_PASS_SSH? | default ""))
    let pass_gpg = ($pass_gpg | default ($env.PINKICK_PASS_GPG? | default ""))
    let ssh_host = ($ssh_host | default ($env.PINKICK_SSH_HOST? | default "127.0.0.1"))
    let ssh_port = ($ssh_port | default (($env.PINKICK_SSH_PORT? | default "22") | into int))

    if $do_force { restart-agent }

    let run_kicks = {||
        if $do_ssh { kick-ssh $ssh_key $pass_ssh $ssh_host $ssh_port }
        if $do_gpg { kick-gpg $gpg_key $pass_gpg }
    }

    if $terminal {
        with-terminal-pinentry $run_kicks
    } else {
        do $run_kicks
    }
}
