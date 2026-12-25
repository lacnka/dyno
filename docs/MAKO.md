# Mako integration

**You do not need Mako.** DynoShell receives the notifications itself. This page is for the case that Mako already
runs when DynoShell starts: then it stays in charge, and DynoShell reads from it. To change over, take Mako out of
what starts with Hyprland, close it, and start DynoShell again.

DynoShell reads Mako's list of current notifications (`makoctl list -j`) and
draws its own banner and notification centre. Without further setup Mako would
also draw its own banner, so every notification would appear twice.

## Hide Mako's banners

1. Either use **Settings > Notifications > Hide Mako's own banners > Add to Mako config**
   (it backs up your config and appends the snippet) or append
   `config/mako-dynoshell.conf` to `~/.config/mako/config` yourself.
2. Run `makoctl reload`.

The snippet defines two modes:

| Mode | Set by | Effect in Mako |
|---|---|---|
| `dynoshell` | the shell, `makoctl mode -a dynoshell` at start, `-r` at exit | `invisible=1`: tracked, not drawn |
| `do-not-disturb` | the Control Centre toggle and its schedule (`makoctl mode -t do-not-disturb`) | `invisible=1`: tracked, not drawn |

Do Not Disturb also holds DynoShell's own banner, except for **critical**
notifications (urgency 2), which still get a banner. Everything stays in the
notification centre. The two modes can be active together.

Turn the behaviour off in *Settings > Notifications* ("Hide Mako's own banners") or by
setting `notificationSuppressDaemonBanners` to `false`.

## What the notification centre shows

Only what Mako currently holds (`makoctl list`). A notification that Mako has
already expired or dismissed is no longer listed, so it leaves the centre too;
it is *not* read back from `makoctl history`. To keep notifications until you
dismiss them, set `default-timeout=0` in your Mako config (this is Mako's
choice, not DynoShell's).

## If the shell crashes

Mako keeps the `dynoshell` mode if the shell is killed (crash, `SIGKILL`) and
then draws nothing. Restore the banners with:

```sh
makoctl mode -r dynoshell
```

The next start of the shell sets the mode again (adding it twice is harmless),
and a hot reload asserts it a second time shortly after start so the old
instance's removal cannot win.

## Versions

- `makoctl list`, `history`, `mode -a/-r` and `invoke` appear in the Mako 1.8
  man page. That page does not document `-j` for `list`; DynoShell passes it
  and expects JSON. **Not verified against a running Mako** in the development
  sandbox; check `makoctl list -j` and `makoctl mode` while the shell runs.
- If the dynoshell section is missing from the Mako config, the setting has no
  visible effect and banners are still duplicated.
