#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-0.1.0}"
APP_NAME="SpotiLyric"
APP_PATH="$ROOT/build/$APP_NAME.app"
ZIP_PATH="$ROOT/build/$APP_NAME-v$VERSION.zip"
TMP_ZIP_PATH="$ROOT/build/.$APP_NAME-v$VERSION.zip.tmp"
SHA_PATH="$ZIP_PATH.sha256"

if [[ "$VERSION" != v* ]]; then
    VERSION="v$VERSION"
    ZIP_PATH="$ROOT/build/$APP_NAME-$VERSION.zip"
    TMP_ZIP_PATH="$ROOT/build/.$APP_NAME-$VERSION.zip.tmp"
    SHA_PATH="$ZIP_PATH.sha256"
fi

"$ROOT/scripts/build-app.sh" release

/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$TMP_ZIP_PATH"
/bin/mv -f "$TMP_ZIP_PATH" "$ZIP_PATH"

cd "$ROOT"
/usr/bin/shasum -a 256 "$ZIP_PATH" > "$SHA_PATH"

echo "$ZIP_PATH"
echo "$SHA_PATH"
