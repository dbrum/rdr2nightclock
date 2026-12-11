# rdr2nightclock

**RDR2 ToD (Time of Day)** is a lightweight macOS desktop and menu-bar clock for **Red Dead Online**. Check the current game time, follow the day/night cycle, and see how long remains until the next transition.

![Compact desktop clock](docs/images/compact.png)

## Features

- Compact Trail Strip that expands into a 24-hour timeline.
- Current in-game time in 12- or 24-hour format.
- Countdown to night, switching to a countdown to day during the night window.
- Movable desktop clock with an optional Keep on Top setting.
- Live menu-bar clock, even when the desktop strip is hidden.
- Session matching when your game's time differs from community time.
- Saved position and preferences, with optional Launch at Login.
- Offline clock operation: no game login, telemetry, or server required.

![Expanded clock and night countdown](docs/images/expanded.png)

## Project status

The native macOS app is implemented and builds for **Apple Silicon and Intel**, targeting **macOS 14 or later**. Signing and notarization for a public installer are still pending. This repository currently provides source and build scripts; it does not yet offer a notarized download.

A Chrome-installable web app (PWA) is planned but **not implemented**. The current app is a live desktop companion, not a WidgetKit extension in macOS's Add Widgets gallery.

## Build and run

You need a Mac with Xcode or the Xcode command line tools installed and a Swift compiler supporting Swift 6. No third-party packages are required.

```sh
git clone https://github.com/dbrum/rdr2nightclock.git
cd rdr2nightclock
bash scripts/test.sh
bash scripts/build.sh
open "build/RDR2 ToD.app"
```

The build produces a universal app at `build/RDR2 ToD.app`. The default build uses a local ad-hoc signature with hardened runtime enabled. For personal use, copy the locally built app into Applications or your user Applications folder.

See [packaging and releases](docs/RELEASING.md) for preview DMGs and the Developer ID signing/notarization workflow. Generated apps, installers, signing credentials, and local preferences are excluded from Git.

## Using the clock

1. Click the time or chevron to expand or collapse the strip.
2. Drag the **Current In Game Time** label or empty header area to move it.
3. Use the pin in the expanded view to keep the clock above other windows.
4. Open settings to change the time format, hide the desktop strip, or enable Launch at Login.
5. Use the **ToD** menu-bar item to restore a hidden clock or quit the app. There is no Dock icon while it runs.

The countdown is elapsed **real-world time remaining until the next game-time boundary**, not your local wall clock. The app does not currently display local time.

### Match your session

Choose **Match my game**, enter the time shown in Red Dead Online using 24-hour format, and press **Match time** as that minute begins. The clock continues at the game's 30× rate. Matching is approximate because a game minute lasts only two real seconds.

The **Matched to your session** indicator stays visible until you choose **Reset** or **Reset to Community Clock**. Calibration persists across app restarts.

## How it works

The clock follows the community formula used by [Jean Ropke's RDO Map](https://github.com/jeanropke/RDOMap/blob/master/assets/js/scripts.js):

```text
gameSeconds = positiveModulo(unixSeconds × 30 + calibrationOffset, 86400)
```

- One game minute = two real seconds.
- One game day = 48 real minutes.
- The community map's night window is **22:00–05:00**.
- The timeline marker and countdown are calculated from the system clock, rather than accumulated timer ticks.

Your Mac's timezone does not affect the game clock, but its system date and time must be correct. The app estimates free-roam time; it does not read the game or connect to Rockstar. Missions and desynchronized sessions may differ. The day/night indicator is not a weather or exact sunrise prediction.

## Development

| Path | Purpose |
| --- | --- |
| `Sources/GameClock.swift` | Time conversion, day/night boundaries, input parsing, and calibration |
| `Sources/ClockView.swift` | Compact and expanded SwiftUI interface |
| `Sources/App.swift` | AppKit window, menu bar, persistence, login items, and wake handling |
| `Tests/GameClockTests.swift` | Clock rate, rollover, calibration, parsing, and boundary checks |
| `scripts/build.sh` | Universal build, generated app icon, and code signing |
| `scripts/package.sh` | Preview or release-candidate DMG packaging |
| `scripts/release.sh` | Developer ID signing, notarization, stapling, and release checks |

Render sample screenshots without changing saved settings:

```sh
"build/RDR2 ToD.app/Contents/MacOS/RDR2ToD" --snapshot "$PWD/build/compact.png"
"build/RDR2 ToD.app/Contents/MacOS/RDR2ToD" --snapshot "$PWD/build/expanded.png" --expanded
```

The app's bundle identifier is `com.dbrum.rdr2tod`. It migrates preferences from the earlier prototype on first launch.

See [CONTRIBUTING.md](CONTRIBUTING.md) for development and bug-report guidance.

## Privacy and attribution

Settings stay on your Mac. Clock operation makes no network requests. Choosing **Community Map** in About opens the external RDO Map website in your browser. Enabling Launch at Login uses macOS Service Management.

This is an independent companion project, not affiliated with or endorsed by Rockstar Games. Red Dead Redemption 2 and Red Dead Online belong to their respective owners. No game artwork or game files are included.

No project license has been selected yet.
