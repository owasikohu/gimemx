#!/usr/bin/env bash
# Extract only the Converter bundle and its launchd job; never run the installer.
set -euo pipefail

if [[ $# != 2 ]]; then
    echo "Usage: $0 OFFICIAL_GOOGLE_JAPANESE_INPUT.dmg NEW_OUTPUT_DIR" >&2
    exit 2
fi
dmg=$(realpath -e -- "$1")
out=$(realpath -m -- "$2")
[[ -f "$dmg" && ! -e "$out" ]] || {
    echo "Provide an existing DMG and a new output directory." >&2
    exit 2
}
sevenzip=${SEVENZIP:-}
if [[ -z "$sevenzip" ]]; then
    sevenzip=$(command -v 7zz || command -v 7z) || {
        echo '7zip is required (Debian: apt install 7zip).' >&2
        exit 2
    }
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
pkg=GoogleJapaneseInput.pkg
job=Library/LaunchAgents/com.google.inputmethod.Japanese.Converter.plist
bundle='Library/Input Methods/GoogleJapaneseInput.app/Contents/Resources/GoogleJapaneseInputConverter.app'
exe="$bundle/Contents/MacOS/GoogleJapaneseInputConverter"

"$sevenzip" e -y "-o$tmp/dmg" -- "$dmg" "GoogleJapaneseInput/$pkg" >/dev/null
"$sevenzip" x -y "-o$tmp/xar" -- "$tmp/dmg/$pkg" "$pkg/Payload" >/dev/null
gzip -dc -- "$tmp/xar/$pkg/Payload" > "$tmp/payload.cpio"
"$sevenzip" x -y "-o$tmp/tree" -- "$tmp/payload.cpio" "./$job" "./$bundle/*" >/dev/null
[[ -f "$tmp/tree/$job" && -f "$tmp/tree/$exe" ]] || {
    echo 'Converter payload not found; package layout may have changed.' >&2
    exit 1
}
chmod u+x -- "$tmp/tree/$exe"
mkdir -- "$out"
cp -a -- "$tmp/tree/Library" "$out/"
sha256sum -- "$dmg"
file -- "$out/$exe"
python3 "$(dirname -- "${BASH_SOURCE[0]}")/../gimemx.py" inspect "$out"
