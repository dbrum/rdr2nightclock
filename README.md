# rdr2nightclock

**RDR2 ToD (Time of Day)** is a Red Dead Online clock for Chrome and macOS. See **Current In Game Time**, follow the day/night cycle, and check the **Countdown to night** (or day during the night window).

**[Open and install the web app](https://dbrum.github.io/rdr2nightclock/)** · **[Download packages](https://github.com/dbrum/rdr2nightclock/releases/latest)**

## Install

### Chrome app — macOS, Windows, and Linux

1. Open **[RDR2 ToD](https://dbrum.github.io/rdr2nightclock/)** in desktop Chrome.
2. Click **Install app** and confirm Chrome's installation prompt. If the prompt is unavailable, use Chrome's address-bar install icon or its menu: **Cast, save, and share → Install page as app**. Menu wording may vary by browser version.
3. Launch RDR2 ToD from your applications or Start menu. It opens in its own window.

Wait for **Ready for offline use** on the first visit. After that, the clock can reopen without a connection, provided the browser retains its site data. No game login or account is needed.

Use **Float clock** in supported desktop Chrome/Edge versions to keep a small clock above other windows. Keep the parent app open while it floats. The web app also works in a normal browser tab without installation.

A PWA installs through the browser, so there is no separate `.exe` or `.dmg` for this version. The release's **web ZIP** contains the static app for local use or self-hosting; see [web setup](docs/WEB.md).

### Native macOS app — preview binary

The [release downloads](https://github.com/dbrum/rdr2nightclock/releases/latest) also include **RDR2-ToD-1.1.0-universal-preview.dmg** for macOS 14 or later, with Apple Silicon and Intel binaries.

**This native preview is ad-hoc signed and is not notarized by Apple.** Downloaded copies may be blocked by Gatekeeper. If you trust the download and choose to run it, launch it once, then use **System Settings → Privacy & Security → Open Anyway**. Follow the [macOS installation and launch instructions](docs/MACOS.md) and [Apple’s official guidance](https://support.apple.com/en-us/102445). A Developer ID signed and notarized native installer is still pending.

Drag the native app to Applications, then launch it. It runs in the menu bar without a Dock icon. It is a desktop companion, not an entry in macOS's Add Widgets gallery.

## Features

| Feature | Chrome PWA | Native macOS |
| --- | --- | --- |
| Live 12/24-hour game time and day/night countdown | Yes | Yes |
| Compact Trail Strip and expanded 24-hour timeline | Yes | Yes |
| Session matching and saved preferences | Yes, per browser profile | Yes, on your Mac |
| Offline operation | After the initial online visit | Yes |
| Clock above other windows | Float clock in supported browsers | Keep on Top |
| Menu-bar clock and Launch at Login | No | Yes |

![Native compact desktop clock](docs/images/compact.png)

![Native expanded clock and night countdown](docs/images/expanded.png)

## Using the clock

Use the chevron to expand or collapse the clock, and the **24-hour time** option to change its format. The countdown measures **real-world time remaining until the next game-time boundary**. It is not your local wall clock.

If your game differs, choose **Match my game**, enter its time in 24-hour format, and press **Match time** as that minute begins. Matching is approximate because one game minute lasts two real seconds. **Matched to your session** stays visible until you choose **Reset**. Calibration persists across restarts; native and web settings are separate.

In the native app, drag the **Current In Game Time** label or empty header area to move the clock. Use its pin to keep it on top, settings for Launch at Login, and the **ToD** menu-bar item to restore a hidden clock or quit.

## How it works

The clock follows the community formula used by [Jean Ropke's RDO Map](https://github.com/jeanropke/RDOMap/blob/master/assets/js/scripts.js):

```text
gameSeconds = positiveModulo(unixSeconds × 30 + calibrationOffset, 86400)
```

- One game minute = two real seconds; one game day = 48 real minutes.
- The community map's night window is **22:00–05:00**.
- The timeline and countdown use your system clock, avoiding accumulated timer drift.

Your timezone does not affect game time, but your device's date and time must be correct. The app estimates free-roam time; it does not read the game or connect to Rockstar. Missions and desynchronized sessions may differ. The night indicator is not a weather or exact sunrise prediction. Browsers may pause hidden tabs; the time recalculates when they resume.

## Develop locally

```sh
git clone https://github.com/dbrum/rdr2nightclock.git
cd rdr2nightclock
```

### Web app

Node.js 20+ runs the tests; Python 3 serves the app. There are no npm dependencies or build steps.

```sh
npm test
npm run serve
# Open http://127.0.0.1:8080
```

See [web development and hosting](docs/WEB.md) for offline caching, updates, and packaging.

### Native macOS

Requires Xcode or command line tools with a Swift 6-capable compiler.

```sh
bash scripts/test.sh
bash scripts/build.sh
open "build/RDR2 ToD.app"
```

The build produces a universal app with a local ad-hoc signature and hardened runtime. See [packaging and releases](docs/RELEASING.md) for preview DMGs and the Developer ID signing/notarization workflow.

| Path | Purpose |
| --- | --- |
| `web/` | Installable PWA, responsive UI, manifest, and offline service worker |
| `web/clock.js` | Browser clock calculations and preference validation |
| `Sources/GameClock.swift` | Native clock calculations and calibration |
| `Sources/ClockView.swift` | Native SwiftUI interface |
| `Sources/App.swift` | Native window, menu bar, persistence, and login items |
| `Tests/` | Native and web clock tests, offline and manifest checks |
| `.github/workflows/` | Native build checks and tested GitHub Pages deployment |
| `scripts/` | Native build/signing and web/native packaging |

See [CONTRIBUTING.md](CONTRIBUTING.md) for development and bug reports.

## Privacy and attribution

The web app downloads static files from GitHub Pages and caches them locally. Hosting providers receive ordinary web requests; the app adds no analytics, accounts, or telemetry. Calibration and preferences stay in your browser's local storage. Clearing site data removes those settings and offline files. Links to GitHub open external pages.

The native app stores settings on your Mac and makes no network requests for clock operation. **Community Map** in About opens an external website. Launch at Login uses macOS Service Management.

This independent companion is not affiliated with or endorsed by Rockstar Games. Red Dead Redemption 2 and Red Dead Online belong to their respective owners. No game artwork or game files are included. No project license has been selected yet.
