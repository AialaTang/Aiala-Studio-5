#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Aiala Studio 5.app"
dest="../Aiala-v5/Aiala Studio 5.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -X Info.plist "$app/Contents/"
cp -X Studio.icns Sample.json "$app/Contents/Resources/"
swiftc -parse-as-library -target arm64-apple-macos14.0 -module-cache-path "${TMPDIR:-/tmp}/Aiala5.SwiftCache" ./*.swift -o "$app/Contents/MacOS/Edition"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
mkdir -p ../Aiala-v5
ditto --norsrc "$app" "$dest"
codesign --verify --deep "$dest"
echo "Built ${dest:A}"
