# Curly JSON Viewer

Native macOS JSON viewer: a Swift/WKWebView shell around a single-file HTML UI.
No Xcode project, no package manager — `swiftc` compiles the shell directly.

## Build, install, run

```sh
./build.sh    # compile, bundle, ad-hoc sign, install to /Applications, refresh LaunchServices
```

After changing anything in `src/`, rebuild and relaunch to see it:

```sh
pkill -x Curly; ./build.sh && open -a "/Applications/Curly JSON Viewer.app" some.json
```

## Layout

- `src/viewer.html` — the entire UI in one file: virtualized tree (only visible
  rows in the DOM, 22px fixed row height), find (case/regex toggles), JSONPath
  filtering, theme dropdown. Keep it dependency-free except for files in `vendor/`.
- `src/main.swift` — native shell: window, menus, centered custom titlebar
  (icon + "file — Curly JSON Viewer"; macOS left-aligns native titles, so we hide
  them and pin our own), the `jsonview://` URL scheme handler that serves bundle
  resources and the currently open file, and a `theme` script message handler
  that syncs NSApp.appearance with the page's theme choice.
- `src/Info.plist` — declares the app as a `public.json` viewer (this is what
  makes it a default-app candidate).
- `src/makeicon.swift` — regenerates `AppIcon.icns`; build.sh runs it only when
  `build/AppIcon.icns` is missing.
- `vendor/jsonpath-plus.umd.cjs` — vendored browser bundle of jsonpath-plus
  (evaluates `$.events[?(@.scanEventCode=='918')]`-style filters).
- `tools/harness.swift` — headless verification: loads viewer.html in an
  offscreen WKWebView, injects a JSON file, runs JS probes (load/search/filter),
  and writes a rendered PNG snapshot. No screen-recording permission needed:

  ```sh
  swift tools/harness.swift <dir-with-viewer.html-and-vendor-js> sample.json out.png [dark]
  ```

## Conventions

- Vendor browser libraries as single files in `vendor/`; don't add npm/SwiftPM.
- Theming: light tokens on `:root`, dark under both the `prefers-color-scheme`
  media query (guarded with `:not([data-theme="light"])`) and
  `[data-theme="dark"]`. New colors must be defined in all three places.
- The web page never reads the filesystem; Swift serves the open file at
  `jsonview://app/doc` and calls `window.__openDocument(meta)`.
- Whole-file `JSON.parse` is a deliberate v1 limit (~100–200MB comfortable);
  don't add streaming complexity without need.
