#!/bin/bash
# Run from the repo root on macOS.
# bash .scripts/render-player.sh /path/to/PortalPreview/Sources
set -euo pipefail
source_dir="${1:?Supply the recording app Sources directory}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
swiftc -emit-library -emit-module -module-name Ink Sources/Ink/*.swift -o "$work/libInk.dylib" -emit-module-path "$work/Ink.swiftmodule"
swiftc -parse-as-library -I "$work" -L "$work" -lInk .scripts/RenderPlayer.swift -o "$work/player"
"$work/player" "$source_dir" assets
