#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sources=(Yearbook5/{Photos,Design,Annual,Monthly,Draw,Tests/Fixture}.swift)
cmd=(swiftc -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/Aiala5.SwiftCache")
"$cmd[@]" "$sources[@]" Yearbook5/{Session,Tests/Checks}.swift -o "$tmp/check"
"$tmp/check"
if [[ ${1:-} == --examples ]]; then
    "$cmd[@]" "$sources[@]" Yearbook5/Tests/Showcase.swift -o "$tmp/showcase"
    "$tmp/showcase"
fi
