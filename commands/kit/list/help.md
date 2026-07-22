List every available Kit and its installation status on this host, tab-separated for machine parsing.

Format: a `name\tstatus` header line, then one `<name>\t<installed|not-installed>` line per Kit. On a NixOS/Home-Manager Host, status reflects the declared effective set (Default Kits List + this host's `kits.nix`). On a Flakes/Legacy-Nix/Locked-down Host, status is checked live against what's actually on the machine.
