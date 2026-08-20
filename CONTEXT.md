# Dotfiles Repo

Personal dotfiles and NixOS host configuration repo (host `Asgard`, with more hosts planned). Three top-level trees: `nix/` (shared plumbing), `hosts/<host>/` (per-host, not shared), and `kits/<name>/` (shared, tool-scoped). There is no top-level `stow/` — every tool, including what used to be "always-on baseline dotfiles," is a Kit; which Kits apply everywhere is controlled by a Default Kits list rather than a separate mechanism.

## Language

**Kit**:
A named, reusable bundle for one tool, installable per-host via `dotfiles kit install|remove <name>` (which edits that host's Kit State File). Lives at `kits/<name>/`, with up to three subdirectories: `nix/` (home-manager module: enable option, package or custom derivation — see Kit Nix), `stow/` (that tool's dotfiles — see Kit Stow), and `container/` (see Kit Container). Which of these a given install uses depends on the Host Kind; `stow/` applies regardless.
_Avoid_: "package" alone (ambiguous with Nix Package); "stow package" (the old, now-eliminated top-level concept)

**Kit Nix**:
The `nix/` subdirectory inside a Kit — a home-manager module declaring `kits.<name>.enable` and, when the Kit needs real packaging, the config behind it. Used on NixOS Hosts and Home-Manager Hosts. Not usable on a Flakes, Legacy-Nix, or Locked-down Host — none of those three have home-manager, only plain Nix (or no Nix at all) to work with.

**System-Reaching Kit**:
A Kit whose on/off state must affect a NixOS system-level option, not just home-manager — because Kit Nix's `kits.<name>.enable` option tree only exists on the home-manager side. `configuration.nix` re-reads the Default Kits List and the host's Kit State File directly and computes its own effective-kit membership for just that option, rather than reaching into home-manager's per-user submodule from the system side. See docs/adr/0010, docs/adr/0013.

**Login-Shell Kit**:
A System-Reaching Kit (currently only `nushell`) whose system-level target is specifically `users.users.<user>.shell`. The Kit itself stays stow-only otherwise (dotfiles fully hand-managed, same as `fish`); the shell package stays unconditionally installed (`environment.systemPackages`) regardless of which shell is active, so toggling the Kit never removes the binary, only changes the login default.

**Kit Container**:
The `container/` subdirectory inside a Kit — `pkg` (the nixpkgs attribute name to fold into `run.sh`'s own shared toolchain image) and `main.sh` (the entrypoint run when the tool is invoked). Used on a Locked-down Host in place of Kit Nix: `dotfiles kit install <name>` there wires the Kit up as an ordinary `run.sh` command (no `dispatch = host`, so it runs inside the container by default) instead of touching home-manager. Leverages `run.sh`'s own container auto-build and package management (`--add <pkg>`) rather than inventing a parallel mechanism.

**Kit Command**:
The optional `kits/<name>/command` file — its content (one line) is the actual runnable command a Kit provides, when that differs from the Kit's own name (`jujitsu` installs `unstable.jujutsu` but the binary is `jj`; `lastpass-cli` → `lpass`; `git-repo` → `repo`) or when a directory-based Kit simply doesn't have a checkable command at all (most don't — `claude`, `fonts`, `scripts`, etc. are config-only or provide many commands, not one). Opt-in only: absence means "nothing to check" for a directory-based Kit. A `kits/simple-kits.nix` entry is the one exception — it defaults to checking the Kit name itself (name-equals-nixpkgs-attribute is already the working convention there) unless a `command` file overrides it. Consumed by `dotfiles host check`'s activation-drift check and `dotfiles kit list`.

**Kit nixpkgs Attribute**:
The optional `kits/<name>/nixpkgs-attribute` file — opts a directory-based Kit into `nix profile install`/`nix-env` on a Flakes/Legacy-Nix Host by declaring its real nixpkgs attribute name. Without it, a directory-based Kit is stow-only on those tiers (a printed note, not a guess) — only a `kits/simple-kits.nix` entry gets that treatment by default, since name-equals-attribute is a real convention there and nowhere else. See docs/adr/0009.

**Default Kits List**:
A shared (not per-host) list of Kit names enabled on every Host by default. A Host's Kit State File can override this per Kit — `enabledKits` adds Kits not in the default list, `excludedKits` turns off a default Kit for that Host only. Replaces the old top-level `stow/` tree's job of "linked everywhere regardless" — former baseline packages (fish, bash, git, ssh, kitty, claude, etc.) become ordinary Kits that simply appear in this list.

**Nix Package**:
A nixpkgs derivation (or custom derivation under `nix/pkgs/`) declared in a host's `configuration.nix`/`home.nix`, directly or via a Kit module.
_Avoid_: "package" alone when Kit is meant

**Task Runner**:
`dotfiles` — a symlink at the repo root to `.run/run.sh` (vendored from `tokuchan/run.sh` as a git submodule at `.run/`). Replaces the Makefile as the single entry point for all repository automation: `dotfiles kit ...`, `dotfiles host ...`, nix rebuilds, stow linking. Commands live in a `commands/` directory tree at the repo root; some dispatch into containers, some dispatch directly on the host. Its own container side (`Dockerfile`, top-level `flake.nix`/`flake.lock` — separate from `nix/flake.nix`) is bootstrapped via `--init-container`/`--init-flake`, with packages managed by `--add`/`--remove`.
_Avoid_: "Makefile" (being retired), "run.sh" (that's the vendored engine; the invoked name is `dotfiles`)

**Containerized Stow**:
`dotfiles stow` (`commands/stow/`) — runs GNU Stow inside `run.sh`'s own container, pinned to a known-good version, rather than trusting whatever `stow` happens to be on `PATH`. The system-packaged stow on Ubuntu/Debian (2.3.1) has a real bug in `--dotfiles` mode when merging into an already-populated target directory — nearly every real Kit target (`~/.config`, `~/.claude`, `~/.ssh`) — confirmed fixed in 2.4.1. Callers must pass `--mirror "$HOME"` at the top level (the container only auto-mounts CWD/project root) and must not add their own `--` before the stow flags (`run.sh` already inserts one before forwarding to `main.sh`). See docs/adr/0008.
_Note_: `dotfiles kit install|remove` only goes through this when the host's own `stow` isn't already `>= 2.4.1` — see Host Stow Fast Path.

**Host Stow Fast Path**:
`kit install`/`kit remove` skip Containerized Stow and call the host's own `stow` directly when it's already `>= 2.4.1` (the version confirmed to have the `--dotfiles` merge bug fixed) — no container image build/pull, no dependency on `run.sh`'s own `flake.lock` resolving. Added after that pin failed for real (a source tarball an old `nixpkgs-unstable` revision pointed at had gone missing upstream). Below that version, or if `stow` isn't on `PATH` at all, falls back to Containerized Stow exactly as before. The plain `dotfiles stow` command itself is unaffected — it always dispatches into the container regardless. See docs/adr/0012.

**Host**:
One machine this repo configures (currently `Asgard`; more planned, not all NixOS). Its files live under `hosts/<host>/`. Managed via `dotfiles host ...` commands, which resolve the current machine's name (see Host Name Resolution) by default to pick which `hosts/<host>/` to act on. `dotfiles host new` scaffolds a fresh `hosts/<name>/{nix,stow}`, probing the live machine to decide which Host Kind it is rather than assuming NixOS.

**Host Name Resolution**:
`dotfiles host name` — the single place every `host`/`kit` command gets the current machine's identity from, rather than each inlining `hostname` separately. Order: an explicit pinned override (`~/.dotfiles-host` file or `DOTFILES_HOST` env var) first, so any ambiguous machine can just be told the answer once; then `$WSL_DISTRO_NAME` if set (keeps multiple WSL distros on one Windows host distinct even when they'd otherwise share its hostname); then plain `hostname`.

**Host Kind**:
How much of a Host can be managed declaratively, from most to least: **NixOS Host** → **Home-Manager Host** → **Flakes Host** → **Legacy-Nix Host** → **Locked-down Host**. The top two produce a `flake.nix` output (`nixosConfigurations`/`homeConfigurations`) and so must be signaled by file presence — flake evaluation is pure and can't probe the live machine. The bottom three produce no flake output at all and share the same file layout (just `kits.nix`), so `dotfiles kit install|remove` tells them apart by live detection (does `nix` exist? does it support flakes? if not, is `podman`/`docker` available?) at the moment the command runs, every time — cheap, self-healing, no stale marker to go wrong. `dotfiles host new` probes the live machine once to decide which of only three shapes to scaffold, rather than assuming NixOS: NixOS (unambiguous — `/etc/NIXOS` or `nixos-rebuild` on `PATH`), Home-Manager, or minimal (`kits.nix` only, covering the bottom three Host Kinds identically). The Home-Manager-vs-minimal choice isn't a detectable fact — it's asked once, interactively (`--home-manager`/`--minimal` flags bypass the prompt); if Nix itself isn't even on `PATH` yet the prompt is skipped entirely and it goes minimal, since home-manager needs Nix regardless.

**NixOS Host**:
A Host where `hosts/<host>/nix/configuration.nix` exists. `flake.nix` produces a `nixosConfigurations.<host>` output; `dotfiles host rebuild-switch` runs `nixos-rebuild switch`. Has the full Host Configuration file set. Kit Nix applies in full.

**Home-Manager Host**:
A Host with no `configuration.nix` but a `home.nix` — Nix + flakes + home-manager installed standalone, no OS-level management by this repo. Covers Ubuntu, Debian, Arch, macOS, BSD, WSL uniformly for now (no per-distro/OS branching yet — split out a distinct Host Kind later only if one of these actually needs different treatment). `flake.nix` produces a `homeConfigurations.<host>` output; `dotfiles host rebuild-switch` runs `home-manager switch`. Kit Nix applies in full.
_Avoid_: "Generic Host" (early draft name, replaced once the tiers below it were sharpened)

**Flakes Host**:
A Host with only `kits.nix` where the live machine has Nix on `PATH` with flakes enabled, but no home-manager. No flake output — nothing to declaratively build. `dotfiles kit install <name>` runs `nix profile install nixpkgs#<name>`, imperative but a real binary on `PATH`. Only works for Kits whose nixpkgs attribute name equals the Kit name (the existing convention from Kit Nix's simple-kit case) — a Kit needing real home-manager config (a `programs.*` block, custom activation) isn't installable here at all; falls back to Kit Container if the Kit has one.

**Legacy-Nix Host**:
Same as Flakes Host but the live Nix has flakes disabled (common on older/stock installs, or corporate policy). `dotfiles kit install <name>` falls back to `nix-env -iA nixpkgs.<name>`, which needs a `nixpkgs` channel configured rather than a flake reference. Otherwise identical constraints to Flakes Host.

**Locked-down Host**:
A Host with only `kits.nix`, same file layout as Flakes/Legacy-Nix, but the live machine has no usable Nix at all — a managed/work-owned environment where you can't install system tools, but `podman` or `docker` is available. `dotfiles kit install <name>` uses Kit Container instead: wires the Kit up as an ordinary `run.sh` command (no `dispatch = host`, so it runs in `run.sh`'s own shared toolchain container by default). Kit Stow still applies — stow needs neither Nix nor home-manager, just a `$HOME`.

**Host Configuration**:
The Nix files for one Host. A NixOS Host has the full set: `configuration.nix`, `home.nix`, `hardware-configuration.nix`, `kits.nix`. A Home-Manager Host has `home.nix` + `kits.nix`. A Flakes, Legacy-Nix, or Locked-down Host has only `kits.nix` — there's no Nix expression to evaluate for them at all, just a plain data file `dotfiles kit install|remove` reads and writes directly.

**Kit State File**:
`hosts/<host>/nix/kits.nix` — a small, machine-managed file listing `enabledKits` (additions to the Default Kits List) and `excludedKits` (removals from it) for that host. Effective Kits for a host = `(Default Kits List ++ enabledKits) - excludedKits`. The only file `dotfiles kit install|remove` writes to; it never edits the hand-authored `home.nix`/`configuration.nix` directly.

**Kit Stow**:
The `stow/` subdirectory inside a Kit (`kits/<name>/stow/`) — dotfiles for that tool, linked only when the Kit is installed on a host (by Kit State File or Default Kits List). Uses GNU Stow's `--dotfiles` translation (`dot-config/` on disk → `.config/` when linked) so the repo tree stays visible rather than full of literally-hidden files.

**Host Stow**:
`hosts/<host>/stow/` — dotfiles specific to one Host that don't belong in any Kit and aren't shared with other hosts. The only stow-managed tree left that isn't a Kit.

**Shared Nix Plumbing**:
Top-level `nix/` — `flake.nix`, `flake.lock`, `overlays/`, `pkgs/` (custom derivations not tied to one Kit or Host, e.g. `westinghouse-whtp203e`, `openport`). Renamed from `nixos/` because that name implied it was the whole NixOS tree; now Hosts and Kits each carry their own nix code too.
_Avoid_: "nixos/" (old name, being retired)
