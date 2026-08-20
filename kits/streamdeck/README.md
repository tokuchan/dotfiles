# streamdeck

Elgato Stream Deck+ support. Elgato ships no Linux client at all, so this
Kit installs [StreamController](https://github.com/StreamController/StreamController)
(GPL-3, GTK4, plugin store) instead — it's the Linux app that actually
supports the Stream Deck+'s dials and touchscreen, not just button-only
models, and is packaged in nixpkgs as `streamcontroller`. `playerctl`
comes along for media-key actions.

Install with `dotfiles kit install streamdeck`.

## This is a System-Reaching Kit (CONTEXT.md)

Non-root access to the device's `hidraw` node needs a system-level udev
rule, which `kits.streamdeck.enable` (home-manager) can't set on its own.
`hosts/Asgard/nix/configuration.nix` re-reads the Kit State File directly
and adds `services.udev.extraRules` when this Kit is enabled — see
docs/adr/0010 and docs/adr/0013. Installing only the home-manager side and
skipping a host rebuild that includes `configuration.nix` leaves
`/dev/hidraw*` root-only and StreamController unable to see the device.

## Button/dial mapping is GUI-configured, not declared here

StreamController's page/dial/plugin layout lives in its own mutable JSON
config, not something this Kit hand-authors via Nix or Stow (no existing
Kit here has GUI-owned runtime state to model against, and fighting the
app's own writes on every launch isn't worth it). Configure it once by
hand after first install, then record the final mapping below so it's
reproducible on a new machine even though the Kit itself doesn't declare
it.

Target layout (fill in as it's actually set up):

- Encoder 1: VolumeMixer plugin (turn) + `playerctl play-pause` via
  RunCommand (push)
- Two keys: `playerctl next` / `playerctl previous` via RunCommand
- N keys: `playerctl open spotify:playlist:<id>` via RunCommand, one per
  favorite playlist — get each URI from Spotify desktop: playlist → `···`
  → Share → Copy Spotify URI.
  **Unverified**: this uses MPRIS's base `OpenUri` method, not the
  `Playlists` interface (confirmed missing from Spotify's Linux client —
  see below). Different, more commonly-implemented method, but hasn't
  been tested against the physical device yet.
- Touchscreen: now-playing/volume display, if StreamController ships one
  out of the box — confirm during setup.

## Deferred: live playlist scrolling on encoder 2

Spotify's Linux client has chronically incomplete MPRIS support and,
per community consensus (SpotPRIS2 and spotify-mpris2-proxy exist as
workarounds), does not implement the optional
`org.mpris.MediaPlayer2.Playlists` interface (`GetPlaylists`/
`ActivatePlaylist`) that would be needed to scroll the actual Spotify
library from a dial. Not yet confirmed live — check once Spotify is
running:

```sh
busctl --user introspect org.mpris.MediaPlayer2.spotify /org/mpris/MediaPlayer2
```

If `Playlists` is genuinely absent, the only path to real playlist
scrolling is Spotify's Web API (OAuth app registration, Premium required
for playback-control endpoints) — a materially bigger lift than the rest
of this Kit. This repo has no sops-nix/agenix; if that route is ever
picked up, follow the existing secrets convention instead (a root-owned
`environmentFile` outside the repo, same as `services.litellm` in
`hosts/Asgard/nix/configuration.nix`).

## Verification

1. `dotfiles kit install streamdeck`
2. `dotfiles host rebuild-switch` (rebuilds both `configuration.nix` for
   the udev rule and `home.nix` for the packages)
3. Plug in the Stream Deck+; `lsusb | grep -i 0fd9` — confirm the product
   ID is `0084` as expected from `python-elgato-streamdeck`'s
   `ProductIDs.py` (the udev rule matches on vendor ID only, so a mismatch
   here doesn't break anything, just worth knowing)
4. Launch `streamcontroller` as your own user — it should see the device
   without a permissions error
5. Configure the mapping above through the GUI; confirm play/pause,
   next/prev, volume dial, and one playlist hotkey actually work with
   Spotify running
