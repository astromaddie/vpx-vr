#!/usr/bin/env bash
# Installs Visual Pinball X (the Steam Frame build) as ordinary Steam library entries.
#
#   ./install-vpx.sh                              on the Frame itself (a terminal or SSH)
#   ./install-vpx.sh --frame steamos@frame.local from a computer that can SSH to the Frame:
#                                                 copies this folder over and runs it there
#   ./install-vpx.sh --add-table FILE [NAME]      adds a library entry for one of your tables
#   ./install-vpx.sh --uninstall                  takes the entries and the install folder away
#                                                 (your tables, ROMs, settings and saves stay)
#
# Options:  --dir DIR     install folder (default ~/Games/VPX)
#           --title NAME  library title of the main entry (default "Visual Pinball X")
#           --prefs DIR   settings and saves folder (default ~/.local/share/VPXFrame/10.8)
#
# What it does on the Frame:
#   - unpacks the build into DIR/releases/<revision> and points DIR/current at it
#     (an older build stays in releases/, so you can go back by hand)
#   - copies upstream's example table to ~/Documents/VPXFrame/Tables
#   - adds the main library entry, which opens the example table, at 72 Hz and 2160 px eyes,
#     run natively through Steam Linux Runtime 4 as a VR app. Steam restarts once for this,
#     so don't run it while you're playing.
#   - --add-table makes one more entry per table of yours, the same way
#
# Tables and ROMs are yours: keep each table in its own folder with its ROMs, music and
# other companion files, and add the .vpx or .vpz from there. Nothing of yours is copied
# or changed. No tables or ROMs are in this download except the upstream example table.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
steam_root="$HOME/.local/share/Steam"
install_dir="$HOME/Games/VPX"
title="Visual Pinball X"
prefs=""
mode="install"
table_file=""
table_name=""
frame_target=""

say() { printf '%s\n' "$*"; }
die() { printf 'install-vpx: %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --frame)     frame_target="${2:-}"; [[ -n "$frame_target" ]] || die "--frame needs the headset's SSH address, like steamos@frame.local"; shift 2 ;;
        --dir)       install_dir="${2:-}"; [[ -n "$install_dir" ]] || die "--dir needs a folder"; shift 2 ;;
        --title)     title="${2:-}"; [[ -n "$title" ]] || die "--title needs a name"; shift 2 ;;
        --prefs)     prefs="${2:-}"; [[ -n "$prefs" ]] || die "--prefs needs a folder"; shift 2 ;;
        --uninstall) mode="uninstall"; shift ;;
        --add-table) mode="add-table"; table_file="${2:-}"; [[ -n "$table_file" ]] || die "--add-table needs a .vpx or .vpz file"
                     shift 2
                     if [[ $# -gt 0 && "$1" != --* ]]; then table_name="$1"; shift; fi ;;
        -h|--help)   sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *)           die "don't know '$1' (try --help)" ;;
    esac
done

# ---- from a computer: run it on the Frame ------------------------------------
if [[ -n "$frame_target" ]]; then
    args=()
    [[ "$install_dir" == "$HOME/Games/VPX" ]] || args+=(--dir "$install_dir")
    [[ "$title" == "Visual Pinball X" ]] || args+=(--title "$title")
    [[ -z "$prefs" ]] || args+=(--prefs "$prefs")
    remote_table=""
    tmp="/tmp/vpx-install-$$"
    say "Copying the installer to $frame_target ..."
    ssh -n "$frame_target" "mkdir -p $tmp"
    scp -q -r "$here"/. "$frame_target:$tmp/"
    case "$mode" in
        uninstall) args+=(--uninstall) ;;
        add-table) # a table on this computer: its whole folder goes along so ROMs stay beside it
                   if [[ -f "$table_file" ]]; then
                       src="$(cd "$(dirname "$table_file")" && pwd)"
                       remote_table="Documents/VPXFrame/Tables/$(basename "$src")"
                       say "Copying $src to the Frame ..."
                       ssh -n "$frame_target" "mkdir -p \"\$HOME/$remote_table\""
                       scp -q -r "$src"/. "$frame_target:$remote_table/"
                       table_file="\$HOME/$remote_table/$(basename "$table_file")"
                   fi
                   args+=(--add-table "$table_file") ;;
    esac
    [[ -z "$table_name" ]] || args+=("$table_name")
    q=""; for a in "${args[@]}"; do q+=" \"$a\""; done
    status=0
    ssh -t "$frame_target" "bash $tmp/install-vpx.sh$q" || status=$?
    ssh -n "$frame_target" "rm -rf $tmp"
    exit $status
fi

[[ "$(uname -m)" == "aarch64" && -d "$steam_root" ]] \
    || die "run this on the Steam Frame (or use --frame steamos@<headset> from a computer)"

prefs="${prefs:-${XDG_DATA_HOME:-$HOME/.local/share}/VPXFrame/10.8}"
shortcut="$here/steam_shortcut.py"
[[ -f "$shortcut" ]] || shortcut="$install_dir/steam/steam_shortcut.py"
game_running() { pgrep -f '[r]eaper SteamLaunch' >/dev/null 2>&1; }

# One launcher per entry, in the install folder. It keeps VPX's settings in $prefs,
# turns the "ask to start VR" question off there, and opens one table (or file) in VR.
write_launcher() {
    local launcher="$1" target="$2"
    local q_root q_prefs q_target
    q_root=$(printf '%q' "$install_dir"); q_prefs=$(printf '%q' "$prefs"); q_target=$(printf '%q' "$target")
    cat > "$launcher" <<EOF_LAUNCHER
#!/usr/bin/env bash
set -euo pipefail
app=$q_root/current/VPinballX_BGFX
pref_dir=$q_prefs
[[ -x "\$app" ]] || { echo "VPX isn't installed at \$app" >&2; exit 1; }
mkdir -p "\$pref_dir"
python3 - "\$pref_dir/VPinballX.ini" <<'PY_VR_CONFIG'
import os, re, sys, tempfile
from pathlib import Path
path = Path(sys.argv[1])
lines = path.read_text(encoding="utf-8").splitlines(keepends=True) if path.exists() else []
start = next((i for i, l in enumerate(lines) if re.match(r"\s*\[PlayerVR\]\s*(?:[;#].*)?$", l, re.I)), None)
changed = False
if start is None:
    if lines and lines[-1].strip():
        lines.append("\n")
    lines.extend(["[PlayerVR]\n", "AskToTurnOn=0\n"])
    changed = True
else:
    end = next((i for i in range(start + 1, len(lines)) if re.match(r"\s*\[[^]]+\]", lines[i])), len(lines))
    key = next((i for i in range(start + 1, end) if re.match(r"\s*AskToTurnOn\s*=", lines[i], re.I)), None)
    if key is None:
        lines.insert(start + 1, "AskToTurnOn=0\n")
        changed = True
    elif re.sub(r"\s*AskToTurnOn\s*=\s*[^;#\r\n]*", "AskToTurnOn=0", lines[key], flags=re.I) != lines[key].rstrip("\r\n"):
        lines[key] = "AskToTurnOn=0\n"
        changed = True
if changed:
    fd, tmp = tempfile.mkstemp(prefix="VPinballX.ini.", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            stream.writelines(lines)
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)
PY_VR_CONFIG
exec "\$app" -prefpath "\$pref_dir" -play $q_target
EOF_LAUNCHER
    chmod 755 "$launcher"
}

register() {   # name, launcher
    python3 "$shortcut" add "$1" "$2" "$install_dir" --vr --compat SteamLinuxRuntime_4-arm64 --refresh 72 --eye 2160
}

# ---- uninstall ---------------------------------------------------------------
if [[ "$mode" == "uninstall" ]]; then
    game_running && die "a game is running; quit it first (Steam restarts to drop the entries)"
    if [[ -f "$install_dir/entries.txt" ]]; then
        entries=()
        while IFS= read -r entry; do [[ -z "$entry" ]] || entries+=("$entry"); done < "$install_dir/entries.txt"
    else
        entries=("$title")
    fi
    for entry in "${entries[@]}"; do
        appid=$(python3 "$shortcut" appid "$entry" 2>/dev/null || true)
        python3 "$shortcut" remove "$entry"
        # what the install wrote for SteamVR under this app id
        if [[ "$appid" =~ ^[0-9]+$ ]]; then
            python3 - "$appid" <<'PY_VRSETTINGS'
import glob, json, os, sys
appid = sys.argv[1]
cfg = os.path.expanduser("~/.config/openvr/config")
path = os.path.join(cfg, "steamvr.vrsettings")
if os.path.exists(path):
    settings = json.load(open(path))
    if settings.pop("steam.app." + appid, None) is not None:
        json.dump(settings, open(path + ".tmp", "w"), indent=3)
        os.replace(path + ".tmp", path)
for f in glob.glob(os.path.join(cfg, "openxr", "steam.app.%s_*_binding.json" % appid)):
    os.remove(f)
PY_VRSETTINGS
        fi
    done
    # the example table copy, if it's still the shipped one, and the folders if nothing else is in them
    ex="$HOME/Documents/VPXFrame/Tables/exampleTable.vpz"
    if [[ -e "$ex" && -e "$install_dir/current/assets/exampleTable.vpz" ]] && diff -rq "$ex" "$install_dir/current/assets/exampleTable.vpz" >/dev/null 2>&1; then
        rm -rf "$ex"
    fi
    rm -rf "$install_dir"
    rmdir "$HOME/Documents/VPXFrame/Tables" "$HOME/Documents/VPXFrame" 2>/dev/null || true
    say "Visual Pinball X is gone from the library. Your tables, settings and saves are still where they were."
    exit 0
fi

# ---- add one of your tables ----------------------------------------------------
if [[ "$mode" == "add-table" ]]; then
    [[ -x "$install_dir/current/VPinballX_BGFX" ]] || die "VPX isn't installed in $install_dir yet; run ./install-vpx.sh first"
    game_running && die "a game is running; quit it first (Steam restarts once)"
    [[ -f "$table_file" ]] || die "no such table: $table_file"
    case "${table_file##*.}" in vpx|VPX|vpz|VPZ) ;; *) die "a table is a .vpx or .vpz file" ;; esac
    table_file="$(cd "$(dirname "$table_file")" && pwd)/$(basename "$table_file")"
    name="${table_name:-$(basename "${table_file%.*}")}"
    slug=$(printf '%s' "$name" | sed -E 's/[^A-Za-z0-9]+/_/g; s/^_+//; s/_+$//')
    [[ -n "$slug" ]] || die "the name needs at least one letter or number"
    mkdir -p "$install_dir/tables"
    launcher="$install_dir/tables/launch-$slug.sh"
    write_launcher "$launcher" "$table_file"
    say "Adding $name to the Steam library (Steam restarts for a moment) ..."
    register "$name" "$launcher"
    grep -qxF "$name" "$install_dir/entries.txt" 2>/dev/null || printf '%s\n' "$name" >> "$install_dir/entries.txt"
    say "Done. $name opens $table_file from where it is, so its ROMs and other files are found beside it."
    exit 0
fi

# ---- install -----------------------------------------------------------------
bundle=$(ls "$here"/VPXFrame-linux-aarch64-*.tar.gz 2>/dev/null | head -n 1 || true)
[[ -n "$bundle" ]] || die "no VPXFrame-linux-aarch64-*.tar.gz next to this script"
game_running && die "a game is running; quit it first (Steam restarts once during the install)"

metadata=$(tar -xOf "$bundle" ./BUILD-METADATA.txt)
revision=$(sed -n 's/^source=//p' <<< "$metadata")
[[ "$metadata" == *architecture=aarch64* && "$metadata" == *openxr=enabled* ]] || die "that bundle isn't a native ARM64 OpenXR build"
[[ "$revision" =~ ^[0-9a-f]{7,40}$ ]] || die "the bundle has no valid source revision"
revision=${revision:0:12}

mkdir -p "$install_dir/releases" "$install_dir/steam"
if [[ -e "$install_dir/current" && ! -L "$install_dir/current" ]]; then
    die "$install_dir/current isn't a link; refusing to replace it"
fi
if [[ -d "$install_dir/releases/$revision" ]]; then
    say "Build $revision is already in $install_dir/releases."
else
    say "Unpacking build $revision to $install_dir ..."
    stage=$(mktemp -d "$install_dir/.stage.XXXXXX")
    trap 'rm -rf "$stage"' EXIT
    tar -xzf "$bundle" -C "$stage"
    [[ -x "$stage/VPinballX_BGFX" && -d "$stage/assets" && -d "$stage/plugins" && -d "$stage/scripts" && -f "$stage/SHA256SUMS" ]] \
        || die "the bundle is missing the app or its data folders"
    (cd "$stage" && sha256sum --strict --check SHA256SUMS >/dev/null) || die "a file in the bundle doesn't match its checksum"
    mv "$stage" "$install_dir/releases/$revision"
    trap - EXIT
fi
ln -sfn "releases/$revision" "$install_dir/.current.new"
python3 -c 'import os,sys; os.replace(sys.argv[1], sys.argv[2])' "$install_dir/.current.new" "$install_dir/current"
cp "$here/steam_shortcut.py" "$install_dir/steam/"
shortcut="$install_dir/steam/steam_shortcut.py"

# the example table, kept outside the versioned build so its saves and cache survive upgrades
tables="$HOME/Documents/VPXFrame/Tables"
mkdir -p "$tables"
if [[ ! -e "$tables/exampleTable.vpz" ]]; then
    cp -a "$install_dir/current/assets/exampleTable.vpz" "$tables/"
fi

launcher="$install_dir/launch-vpx.sh"
write_launcher "$launcher" "$tables/exampleTable.vpz"
say "Adding $title to the Steam library (Steam restarts for a moment) ..."
register "$title" "$launcher"
grep -qxF "$title" "$install_dir/entries.txt" 2>/dev/null || printf '%s\n' "$title" >> "$install_dir/entries.txt"

cat <<EOF

Done. Start $title from your Steam library; it opens the upstream example table.

Your own tables and ROMs: keep each table in its own folder with its ROMs and other files,
for example $tables/<table name>/, then add it with

    $install_dir/install-vpx.sh --add-table "<path to the .vpx or .vpz>" "<name>"

(or run ./install-vpx.sh --add-table ... from this download folder). Each table gets its own
library entry. Settings and saves: $prefs
EOF
cp "$here/install-vpx.sh" "$install_dir/install-vpx.sh"
