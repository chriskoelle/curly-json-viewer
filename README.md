# Curly JSON Viewer

A tiny native macOS JSON viewer (Dadroit-style): expand/collapse tree, find with
case/regex toggles, JSONPath filtering, path-to-clipboard status bar, light/dark
theme toggle. Registers as a handler for `.json` files so it can be set as the
default app.

<img width="1212" height="924" alt="screenshot" src="https://github.com/user-attachments/assets/1c518fc0-ce2e-4583-98c5-de74dccd83c6" />

## Architecture

- `src/viewer.html` — the entire UI: a virtualized tree (only visible rows are in
  the DOM), search, and JSONPath filtering. Runs in a WKWebView.
- `src/main.swift` — the native shell: window, menus, file-open events
  (double-click / Open With / drag to Dock), and a `jsonview://` URL scheme
  handler that serves the bundle resources and the currently open file to the
  web view.
- `vendor/jsonpath-plus.umd.cjs` — vendored [jsonpath-plus] browser bundle
  (evaluates filter expressions like `$.events[?(@.scanEventCode=='918')]`).
- `src/makeicon.swift` — renders `AppIcon.icns` (run automatically by the build
  when `build/AppIcon.icns` is missing).

No Xcode project, no package manager. `swiftc` compiles the shell directly.

[jsonpath-plus]: https://github.com/JSONPath-Plus/JSONPath

## Build & install

```sh
./build.sh   # builds build/Curly JSON Viewer.app and installs to /Applications
```

To make it the default for `.json`: Get Info on any `.json` file → Open With →
Curly JSON Viewer → Change All. (Programmatic default-setting is blocked by
macOS consent requirements.)

## Usage

- ⌘O or drag-and-drop to open a file; double-click `.json` files once set as default.
- ⌘F focuses Find (↩ next, ⇧↩ previous; `Aa` = match case, `.*` = regex).
- ⌘J focuses the JSONPath input (↩ applies, ⎋ clears).
- Arrow keys navigate the tree; ⌥-click a disclosure triangle to expand/collapse
  the whole subtree.
- Click the path in the status bar to copy it.
- Theme dropdown in the toolbar: System / Light / Dark (remembered across launches).

## Known limits

- Whole file is parsed in memory (`JSON.parse`) — fine up to ~100–200 MB,
  not a multi-GB-file tool.
- Single window; opening another file replaces the current one.
