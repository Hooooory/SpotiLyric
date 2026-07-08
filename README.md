# SpotiLyric

<p align="right">
  English | <a href="./README.zh-CN.md">简体中文</a>
</p>

Live Spotify lyrics, right in your macOS menu bar.

SpotiLyric is a lightweight open-source macOS app that reads your local Spotify playback state and shows synced lyrics in the menu bar or in a small floating desktop window.

## Preview

![SpotiLyric menu bar lyrics](docs/images/menu-bar.png)

![SpotiLyric floating lyrics](docs/images/floating.png)

## Features

- Live synced lyrics in the macOS menu bar
- Optional floating desktop lyrics window
- Display modes:
  - Menu bar only
  - Floating window only
  - Menu bar + floating window
- No Spotify OAuth login required
- Reads local Spotify playback with AppleScript
- Synced lyrics from [LRCLIB](https://lrclib.net/)
- Fuzzy lyrics search fallback when exact matching fails
- Local lyrics cache
- Adjustable lyric offset
- Resizable floating lyrics window
- Diagnostics window with local logs

## Download

Download the latest release zip from GitHub Releases:

```text
SpotiLyric-vx.y.z.zip
```

Then:

1. Unzip it.
2. Move `SpotiLyric.app` to your `Applications` folder.
3. Right-click `SpotiLyric.app` and choose **Open**.
4. Allow SpotiLyric to control Spotify when macOS asks for Automation permission.
5. Use the menu bar icon to open settings.

Because current release builds are unsigned, macOS may show a Gatekeeper warning on first launch. Right-click → Open is expected for now.

## Requirements

- macOS 14 or later
- Spotify for Mac
- Internet connection for fetching lyrics

## How it works

SpotiLyric does not read Spotify’s internal lyrics directly.

Instead, it:

1. Reads the currently playing Spotify track from the local Spotify app using AppleScript.
2. Uses the track title, artist, album, and duration to query LRCLIB.
3. Falls back to fuzzy LRCLIB search if the exact query fails.
4. Parses synced LRC lyrics.
5. Matches the current lyric line against Spotify’s playback position.

This means Spotify may show lyrics for a song while SpotiLyric cannot. Spotify uses its own licensed lyrics source, while SpotiLyric currently uses LRCLIB.

## Permissions

On first use, macOS may ask whether SpotiLyric can control Spotify. This is required so SpotiLyric can read:

- Current track title
- Artist
- Album
- Playback position
- Play/pause state

You can change this later in:

```text
System Settings → Privacy & Security → Automation
```

## Diagnostics

If lyrics are not loading, open:

```text
Menu bar icon → Diagnostics…
```

Logs are written to:

```text
~/Library/Logs/SpotiLyric/spotilyric.log
```

The diagnostics view helps distinguish between:

- Spotify not running
- No active playback
- LRCLIB exact lookup miss
- LRCLIB fuzzy search miss
- Lyrics found but no synced timestamps
- Network/API errors

## Build from source

```shell
scripts/build-app.sh release
open build/SpotiLyric.app
```

For development:

```shell
swift run SpotiLyric
```

Note: this project is a Swift Package. The app bundle is assembled by `scripts/build-app.sh`.

## Package a release zip

```shell
scripts/package-release.sh 0.1.0
```

This creates:

```text
build/SpotiLyric-v0.1.0.zip
build/SpotiLyric-v0.1.0.zip.sha256
```

Upload the zip to GitHub Releases.

## Screenshot assets

Recommended README assets:

```text
docs/images/menu-bar.png
docs/images/floating.png
docs/images/settings.png   # optional
docs/images/demo.gif       # optional
```

The current README already displays `menu-bar.png` and `floating.png`. You can add `settings.png` or `demo.gif` later if you want a richer demo.

## Roadmap

- Signed and notarized builds
- Better lyrics source fallback
- Optional DMG packaging
- Auto-update support

## License

MIT
