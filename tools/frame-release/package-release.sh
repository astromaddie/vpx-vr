#!/usr/bin/env bash
# Builds VPX-v<version>-SteamFrame-install.zip from the Steam Frame ARM64 workflow's artifact.
#   gh run download <run id> -R astromaddie/vpx-vr -D art
#   tools/frame-release/package-release.sh <version> <folder holding VPXFrame-linux-aarch64-*.tar.gz> <out dir>
set -euo pipefail
version=${1:?version, like 0.1.0}; art=${2:?artifact folder}; out=${3:?output folder}
here="$(cd "$(dirname "$0")" && pwd)"
bundle=$(find "$art" -name 'VPXFrame-linux-aarch64-*.tar.gz' | head -n 1)
[[ -n "$bundle" ]] || { echo "no bundle in $art" >&2; exit 1; }
(cd "$(dirname "$bundle")" && shasum -a 256 -c "$(basename "$bundle").sha256")
pkg="VPX-v$version-SteamFrame"
rm -rf "$out/$pkg"; mkdir -p "$out/$pkg"
cp "$bundle" "$here/install-vpx.sh" "$here/steam_shortcut.py" "$out/$pkg/"
cp "$here/../../LICENSE" "$out/$pkg/LICENSE.txt"
sed "s/@VERSION@/$version/" "$here/README.txt.in" > "$out/$pkg/README.txt"
chmod +x "$out/$pkg/install-vpx.sh"
(cd "$out" && rm -f "$pkg-install.zip" && zip -q -r "$pkg-install.zip" "$pkg" && shasum -a 256 "$pkg-install.zip" > SHA256SUMS)
# nothing of anyone's game may be in the zip
if unzip -Z1 "$out/$pkg-install.zip" | grep -Ei '\.(vpx|zip|rom|bin)$|/roms/'; then echo "game data in the zip" >&2; exit 1; fi
unzip -l "$out/$pkg-install.zip"
