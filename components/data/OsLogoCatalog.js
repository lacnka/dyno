.pragma library

// Operating-system logos selectable in Settings > Appearance.
//
// Every logo lives in assets/os-logos/<id>.svg: one flat black shape on a
// square viewBox, no card and no colour, so the shell tints it with the text
// colour of the surface it is drawn on (see AdaptiveIcon). Self-contained (no
// external references), so the catalog never depends on a system icon theme.
// See assets/os-logos/NOTICE.md for provenance and trademarks.
//
// To add a logo: drop <id>.svg into assets/os-logos/ and add one row here.
// scripts/validate-static.py fails if a row has no matching file.

var DEFAULT_ID = "cachyos"

// [id, display label]
var rows = [
    ["apple", "Apple macOS / iOS"],
    ["windows", "Microsoft Windows 11"],
    ["android", "Android"],
    ["linux", "Linux (Tux)"],
    ["almalinux", "AlmaLinux"],
    ["alpine", "Alpine Linux"],
    ["aosc", "AOSC OS"],
    ["arch", "Arch Linux"],
    ["archcraft", "Archcraft"],
    ["archlabs", "ArchLabs"],
    ["arcolinux", "ArcoLinux"],
    ["artix", "Artix Linux"],
    ["asahi", "Asahi Linux"],
    ["biglinux", "BigLinux"],
    ["cachyos", "CachyOS"],
    ["centos", "CentOS"],
    ["coreos", "CoreOS"],
    ["debian", "Debian"],
    ["deepin", "Deepin"],
    ["devuan", "Devuan"],
    ["elementary", "elementary OS"],
    ["endeavouros", "EndeavourOS"],
    ["fedora", "Fedora"],
    ["freebsd", "FreeBSD"],
    ["garuda", "Garuda Linux"],
    ["gentoo", "Gentoo"],
    ["gnu-guix", "GNU Guix System"],
    ["grapheneos", "GrapheneOS"],
    ["hyperbola", "Hyperbola GNU/Linux-libre"],
    ["illumos", "illumos"],
    ["kaios", "KaiOS"],
    ["kali-linux", "Kali Linux"],
    ["neon", "KDE neon"],
    ["kubuntu", "Kubuntu"],
    ["lineageos", "LineageOS"],
    ["linux-mint", "Linux Mint"],
    ["locos", "Loc-OS"],
    ["lubuntu", "Lubuntu"],
    ["lxle", "LXLE"],
    ["mageia", "Mageia"],
    ["mandriva", "Mandriva"],
    ["manjaro", "Manjaro"],
    ["mx", "MX Linux"],
    ["nixos", "NixOS"],
    ["nobara", "Nobara"],
    ["openbsd", "OpenBSD"],
    ["opensuse", "openSUSE"],
    ["opensuse-leap", "openSUSE Leap"],
    ["opensuse-tumbleweed", "openSUSE Tumbleweed"],
    ["openwrt", "OpenWrt"],
    ["parabola", "Parabola GNU/Linux-libre"],
    ["parrot", "Parrot OS"],
    ["pop-os", "Pop!_OS"],
    ["postmarketos", "postmarketOS"],
    ["proxmox", "Proxmox VE"],
    ["puppy-linux", "Puppy Linux"],
    ["qubes", "Qubes OS"],
    ["raspberry-pi", "Raspberry Pi OS"],
    ["reactos", "ReactOS"],
    ["rhel", "Red Hat Enterprise Linux"],
    ["rocky", "Rocky Linux"],
    ["sabayon", "Sabayon"],
    ["sailfishos", "Sailfish OS"],
    ["slackware", "Slackware"],
    ["solus", "Solus"],
    ["suse", "SUSE Linux Enterprise"],
    ["tails", "Tails"],
    ["trisquel", "Trisquel"],
    ["truenas", "TrueNAS"],
    ["ubuntu", "Ubuntu"],
    ["ubuntu-mate", "Ubuntu MATE"],
    ["vanilla-os", "Vanilla OS"],
    ["void", "Void Linux"],
    ["xerolinux", "XeroLinux"],
    ["xubuntu", "Xubuntu"],
    ["zorin", "Zorin OS"]
]

// Ids that existed in earlier versions and now point at a related logo (a
// derivative shows its parent distribution, a renamed logo its new id). Any
// other unknown id falls back to DEFAULT_ID.
var aliases = {
    "raspbian": "raspberry-pi",
    "antergos": "arch",
    "korora": "fedora",
    "ubuntu-budgie": "ubuntu",
    "ubuntu-studio": "ubuntu"
}

var entries = rows.map(function (row) {
    return {
        id: row[0],
        label: row[1],
        source: "assets/os-logos/" + row[0] + ".svg"
    }
})

// The catalogued id for `id`: the id itself, its alias, or the default.
function canonicalId(id) {
    var key = String(id)

    if (Object.prototype.hasOwnProperty.call(aliases, key))
        key = aliases[key]

    return getById(key) ? key : DEFAULT_ID
}

function getById(id) {
    for (var i = 0; i < entries.length; ++i) {
        if (entries[i].id === id)
            return entries[i]
    }

    return null
}

// Path (relative to the project root) of the logo for `id`,
// falling back to the default logo for unknown ids.
function sourceFor(id) {
    return getById(canonicalId(id)).source
}
