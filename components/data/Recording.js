.pragma library

// Screenshots and screen recordings: the commands that make them, where the
// video went and the notice that says so.
// Pure; tested in tests/unit/recording.test.cjs.

// The person's own folder for `kind` ("PICTURES" or "VIDEOS"), which can have
// another name ("Gambar"): from the environment, else from the file every
// desktop keeps them in, else the English name.
function folderScript(kind, fallback) {
    return 'dir=${XDG_' + kind + '_DIR:-}\n'
        + 'names=${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs\n'
        + 'if [[ -z $dir && -r $names ]]; then\n'
        + '    dir=$(. "$names" > /dev/null 2>&1; printf %s "${XDG_' + kind + '_DIR:-}") || dir=\n'
        + 'fi\n'
        // An entry that was turned off names the home folder itself.
        + 'if [[ $dir != /* || ${dir%/} == "${HOME%/}" ]]; then dir=$HOME/' + fallback + '; fi\n'
}

var SCREENSHOT_COMMAND = ["bash", "-c",
    'set -euo pipefail\n'
    + folderScript("PICTURES", "Pictures")
    + 'mkdir -p -- "$dir/Screenshots"\n'
    + 'output="$dir/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png"\n'
    + 'grim "$output"\n'
    + 'wl-copy --type image/png < "$output"']

// `audioSource` is the PulseAudio source to record along, or "".
function recordCommand(audioSource) {
    return ["bash", "-c",
        'set -euo pipefail\n'
        + folderScript("VIDEOS", "Videos")
        + 'mkdir -p -- "$dir/ScreenRecordings"\n'
        // MKV stays playable when the recorder has to be ended by force.
        + 'output="$dir/ScreenRecordings/recording-$(date +%Y%m%d-%H%M%S).mkv"\n'
        + 'printf "%s\\n" "$output"\n'
        + 'exec wf-recorder -f "$output" ${1:+"--audio=$1"}',
        "dynoshell-recording", String(audioSource || "")]
}

// The recording script prints the file it writes to, then wf-recorder takes
// over standard output; the path is the first line that names a .mkv file.
function savedPath(stdoutText) {
    var lines = String(stdoutText || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (/\.mkv$/.test(line))
            return line
    }
    return ""
}

function fileName(path) {
    var parts = String(path || "").split("/")
    return parts[parts.length - 1]
}

// forced: wf-recorder ignored the stop request and had to be ended. With the
// microphone that always happens (a wf-recorder limit), so it is no warning.
function noticeCommand(path, forced, withMic) {
    var name = fileName(path)
    var where = name !== "" ? name : "the recordings folder"
    if (forced && !withMic)
        return ["notify-send", "--app-name=DynoShell", "--urgency=normal", "--icon=media-record",
                "Recording stopped", "The recorder did not finish by itself, so it was stopped. Saved as " + where
                + "; the last second may be missing."]
    return ["notify-send", "--app-name=DynoShell", "--urgency=low", "--icon=media-record",
            "Recording saved", "Saved as " + where + "."]
}
