#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${1:-release}"
OUTPUT="$ROOT/build/SpotiLyric.app"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/private/tmp/spotilyric-module-cache}"
export SWIFTPM_MODULECACHE_OVERRIDE="${SWIFTPM_MODULECACHE_OVERRIDE:-$CLANG_MODULE_CACHE_PATH}"

cd "$ROOT"
swift build --disable-sandbox -c "$CONFIGURATION"
BIN_PATH="$(swift build --disable-sandbox -c "$CONFIGURATION" --show-bin-path)"

mkdir -p "$OUTPUT/Contents/MacOS" "$OUTPUT/Contents/Resources"
cp "$BIN_PATH/SpotiLyric" "$OUTPUT/Contents/MacOS/SpotiLyric"
cp "$ROOT/Resources/Info.plist" "$OUTPUT/Contents/Info.plist"
codesign --force --deep --sign - "$OUTPUT"

echo "$OUTPUT"
