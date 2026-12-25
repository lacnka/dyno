# Operating-system logos

Each `<id>.svg` in this directory is selectable in **Settings > Appearance** and
listed in `components/data/OsLogoCatalog.js`.

## Format

Every file is one flat black shape (`fill="#000"`) on a square `viewBox`: no
card, no colour, no gradient. The shell tints the shape with the text colour of
the surface it is drawn on (`AdaptiveIcon`), so the same file works on dark and
light surfaces. `tests/unit/os-logo-catalog.test.cjs` enforces this.

## Provenance

The path data of every logo is unchanged. Only the wrapper was normalised: the
original `<svg>` element was replaced, metadata, gradients, text and fills were
removed, and the `viewBox` was cropped to a square around the drawn shape so all
logos have a similar visual size.

| Files | Source | Licence of the file collection |
|---|---|---|
| `apple`, `android`, `linux`, `grapheneos`, `lineageos`, `sailfishos`, `kaios`, `almalinux`, `alpine`, `arch`, `artix`, `asahi`, `cachyos`, `centos`, `debian`, `deepin`, `elementary`, `endeavouros`, `fedora`, `freebsd`, `garuda`, `gentoo`, `kali-linux`, `kubuntu`, `linux-mint`, `lubuntu`, `manjaro`, `mx`, `neon`, `nixos`, `nobara`, `openbsd`, `opensuse`, `openwrt`, `parrot`, `pop-os`, `proxmox`, `qubes`, `raspberry-pi`, `reactos`, `rhel`, `rocky`, `slackware`, `solus`, `suse`, `tails`, `truenas`, `ubuntu`, `ubuntu-mate`, `void`, `xubuntu`, `zorin` | [Simple Icons](https://simpleicons.org) 16.41.0 (`apple` is the Apple logo as drawn by Simple Icons) | CC0 1.0 |
| `windows` | Simple Icons **9.21.0** `windows11.svg` (Windows 11 mark: four squares). Newer Simple Icons releases no longer include Microsoft marks | CC0 1.0 |
| `aosc`, `archcraft`, `archlabs`, `arcolinux`, `biglinux`, `coreos`, `devuan`, `gnu-guix`, `hyperbola`, `illumos`, `locos`, `lxle`, `mageia`, `mandriva`, `opensuse-leap`, `opensuse-tumbleweed`, `parabola`, `postmarketos`, `puppy-linux`, `sabayon`, `trisquel`, `vanilla-os`, `xerolinux` | [Font Logos](https://github.com/Lukas-W/font-logos) 1.4.0 (`vectors/`) | Unlicense (public domain) |

Both collections state that the artwork they ship is released under the licence
above, while the **marks themselves remain trademarks of their owners**. Simple
Icons' own disclaimer asks users to check each icon's licence data; that data is
in the `simple-icons` package (`data/simple-icons.json`).

## Replaced in the monochrome update

The earlier set of coloured theme tiles (MacTahoe icon theme, GPL-3.0) and the
two hand-drawn tiles for Apple and Windows were removed. Logos for which no
monochrome source with a free licence was found were dropped: Chakra, KaOS,
Linux Lite, SteamOS. A stored selection of a removed logo falls back as listed in
`OsLogoCatalog.aliases` (for example `raspbian` shows Raspberry Pi OS,
`ubuntu-studio` shows Ubuntu) or to the default logo.

## Trademarks

Every logo is the property of its respective owner and is used here only to
identify the operating system the user runs. Their inclusion does not imply
endorsement.

## System icon theme (separate concern)

`shell.qml` declares `//@ pragma IconTheme MacTahoe-blue`. That line asks the
shell to resolve *application and tray icons* from an icon theme named
`MacTahoe-blue` **installed on the system**. It has nothing to do with the files
in this directory, and the shell still starts (with the default icon theme) if
that theme is not installed.
