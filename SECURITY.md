# Security policy

DynoShell runs as your user inside your Wayland session. It starts helper programs (for example `wl-paste`, `cliphist`,
`makoctl`, `hyprctl`) and records clipboard history unless you turn that off. It opens no network ports. It makes
outgoing HTTPS requests to the public Open-Meteo API (weather) and to this repository on GitHub (updates).

## Reporting a vulnerability

Please **do not open a public issue** for a security problem. Use GitHub's private vulnerability reporting
(*Security > Report a vulnerability* on this repository). Include what you found, how to reproduce it and the version
(`VERSION` file). You will get an answer as soon as the maintainer can read it; this is a hobby-scale project, so
there is no guaranteed response time.

## Scope

Examples of things worth reporting: a way for a notification, clipboard item, file name or setting to run a command,
a path that lets the installer or uninstaller change files outside DynoShell's directories without consent, or a leak
of clipboard history. Known and documented behaviour is not a vulnerability: clipboard history is stored unencrypted by
`cliphist` in your cache directory (see the manual), and the shell trusts the user who runs it.

## Supported versions

Only the latest release receives fixes.
