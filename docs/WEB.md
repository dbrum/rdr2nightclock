# Web app setup and hosting

## Install and use

Open https://dbrum.github.io/rdr2nightclock/ in desktop Chrome, choose **Install app**, and confirm the browser prompt. The installed PWA opens in its own window. Browser menus also offer installation if the in-page prompt is unavailable. No extension or Chrome Web Store package is needed.

Keep the app open until **Ready for offline use** appears. Offline availability depends on the browser retaining site data. Private browsing, storage restrictions, or clearing browser data can prevent persistence. Updates download when you revisit online and may reload the open app; calibration stays saved.

**Float clock** uses Document Picture-in-Picture where supported. It stays above other windows while its parent page remains open. Close the floating window or choose **Return clock** to return it. Matching from the floating clock opens the dialog in the parent window. The PWA has no native menu-bar item or Launch at Login control.

Uninstall using Chrome's app menu. Clear site data separately if you also want to remove preferences and cached files.

## Run the downloaded web package

Download and extract `RDR2-ToD-VERSION-web.zip` from [Releases](https://github.com/dbrum/rdr2nightclock/releases). With Python 3 installed, open a terminal in the extracted folder:

```sh
python3 -m http.server 8080 --bind 127.0.0.1
```

Visit http://127.0.0.1:8080. Do not double-click `index.html`: ES modules and offline installation need HTTP on localhost or HTTPS. The ZIP is a portable set of web files, not an operating-system installer. Most users should install the hosted app instead.

## Development

Serve `web/` from the repository root with `npm run serve`. Run `npm test` with Node.js 20+; no npm install is needed. The app has no third-party JavaScript, fonts, or runtime dependencies.

Keep browser calculations in `web/clock.js` aligned with `Sources/GameClock.swift`. Check the day/night boundaries, midnight, both formats, matching/reset, saved preferences, compact/expanded views, narrow layouts, floating mode, and offline reload after UI or service-worker changes.

The service worker caches all app assets. **Bump the version suffix in `web/sw.js`'s `CACHE` name whenever cached files change**, otherwise existing users can retain old assets. For local development, Chrome DevTools → Application → Service Workers provides update/unregister controls. Clearing site data also clears calibration.

## Self-host or deploy

Serve the contents of `web/` over HTTPS. Relative manifest IDs, start URLs, asset paths, and worker scope allow hosting under a subdirectory. The server must serve JavaScript with the appropriate MIME type and the manifest as JSON or `application/manifest+json`. No backend, database, environment variables, or credentials are required. Use short cache lifetimes for `sw.js` so browsers can discover updates.

On this repository, GitHub Pages uses **GitHub Actions** as its source. The `PWA tests and GitHub Pages` workflow tests pull requests and deploys `web/` after tests pass on `main`. It requires the repository's Pages feature enabled and GitHub's standard Pages workflow permissions. Only the `web/` directory is published.

## Package

```sh
bash scripts/package-web.sh
```

This creates a versioned web ZIP and SHA-256 checksum in `dist/`, using the version in `package.json`. The ZIP includes the app and brief installation instructions. Generated archives stay out of Git and are uploaded as GitHub Release assets.
