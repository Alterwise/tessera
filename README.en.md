<p align="center">
  <img src="docs/images/hero-en.png" alt="Tessera: snap windows into place with the keyboard or by dragging" width="100%">
</p>

<p align="center">
  <a href="https://github.com/maxiaoyancn/tessera/releases/latest"><b>Download</b></a> ·
  <a href="#install">Install</a> ·
  <a href="#faq">FAQ</a> ·
  <a href="README.md">中文</a>
</p>

Tessera is a macOS window manager that lives in the menu bar. Press a shortcut, or drag a window to a screen edge, and it snaps the window into halves, thirds, quarters, sixths and more. It's especially handy on ultrawide screens and with several displays.

- **Free and open source** (MIT), no in-app purchases
- **Small**: about 1 MB, built only on Apple frameworks with no third-party code
- **Quiet**: no network access, no data collection
- **Apple silicon and Intel**, macOS 14 or later; English and Chinese

## 29 layouts, one shortcut away

Halves, quarters, thirds, two-thirds, four columns, sixths, maximize, center, restore and moving between displays: 29 actions in all. The default shortcuts start with ⌃⌥, so they'll feel familiar if you've used other window tools. Every shortcut can be changed or cleared.

<p align="center"><img src="docs/images/layouts-en.png" alt="The 29 layouts and their default shortcuts" width="100%"></p>

<details>
<summary>All default shortcuts</summary>

| Action | Default shortcut |
|---|---|
| Left / right / top / bottom half | ⌃⌥← / ⌃⌥→ / ⌃⌥↑ / ⌃⌥↓ |
| Top left / top right / bottom left / bottom right quarter | ⌃⌥U / ⌃⌥I / ⌃⌥J / ⌃⌥K |
| Left / center / right third | ⌃⌥D / ⌃⌥F / ⌃⌥G |
| Left / center / right two thirds | ⌃⌥E / ⌃⌥R / ⌃⌥T |
| Columns 1–4 | ⌃⌥1 / ⌃⌥2 / ⌃⌥3 / ⌃⌥4 |
| Sixths, top row: left / center / right | ⌃⌥⇧U / ⌃⌥⇧I / ⌃⌥⇧O |
| Sixths, bottom row: left / center / right | ⌃⌥⇧J / ⌃⌥⇧K / ⌃⌥⇧L |
| Maximize | ⌃⌥↩ |
| Center (keeps the size) | ⌃⌥C |
| Restore (back to the frame before snapping) | ⌃⌥⌫ |
| Next / previous display | ⌃⌥⌘→ / ⌃⌥⌘← |

Shortcuts act on the front window. On a display in portrait orientation, thirds, two-thirds, columns and sixths are sliced into rows instead.

</details>

## Drag to an edge to snap

Drag a window by its title bar to a screen edge or corner: a translucent preview shows where it will go, and it snaps there when you let go. Hold ⇧ while dragging and the screen splits into a 3×2 grid of sixths; along the bottom edge it becomes four columns. Drag a snapped window away and it goes back to its earlier size.

<p align="center"><img src="docs/images/drag-en.png" alt="Drag zones: corners, edges, top and bottom, and the grid shown while holding Shift" width="100%"></p>

## Several displays: press again to move next door

When a window already fills a layout at a screen edge, pressing the same shortcut again moves it to the neighboring display in that direction, mirrored: Left Half again (⌃⌥←) puts it on the right half of the display on the left. Displays stacked vertically work the same way. With ⌃⌥⌘← / →, a window keeps its relative position and size on the other display.

<p align="center"><img src="docs/images/edge-switch-en.png" alt="Pushing a window to the next display" width="100%"></p>

## Custom layouts

Need something the 29 layouts don't cover? Drag across a 12×6 grid or type percentages to make your own. Give it a name and a shortcut, and it shows up in the menu bar next to the built-in ones.

<p align="center"><img src="docs/images/settings-custom-en.png" alt="Custom layouts settings" width="720"></p>

## App workspaces: your desk in one keystroke

Arrange the apps you use together, click + › “New from Current Windows” under the workspace list in Settings, and bring it back later with one shortcut. For example, “Coding”: VS Code on the left two-thirds of the main display, Chrome on the right third, Slack on the other display. Apps that aren't running are opened first; if a recorded display isn't connected, the window goes to the main display.

<p align="center"><img src="docs/images/settings-workspaces-en.png" alt="App workspaces settings" width="720"></p>

## Make it yours

- **Window gaps** between windows and around the screen edges
- **Drag behavior**: edge sensitivity, preview color and opacity, and an optional key (⌥ / ⌃ / ⌘) to hold for snapping
- **Excluded apps**: while a game or remote desktop app is in front, Tessera leaves your shortcuts to it
- **Language**: system default, English or Chinese
- **Open at login** and **settings export / import**

<p align="center">
  <img src="docs/images/settings-general-en.png" alt="General settings" width="49%">
  <img src="docs/images/settings-drag-en.png" alt="Dragging settings" width="49%">
</p>

## Install

Requirements: macOS 14 (Sonoma) or later, on a Mac with Apple silicon or an Intel processor.

1. Download `Tessera-<version>.zip` from [Releases](https://github.com/maxiaoyancn/tessera/releases/latest), unzip it and move `Tessera.app` to Applications.
2. macOS blocks it the first time you open it, because the app isn't notarized by Apple (the author has no paid developer account). Either:
   - open System Settings › Privacy & Security, find the message about Tessera near the bottom and click “Open Anyway”; or
   - run this in Terminal:
     ```bash
     xattr -dr com.apple.quarantine /Applications/Tessera.app
     ```
3. Grant permission: Tessera needs permission to control your Mac to move and resize other apps' windows. The first time you open it, a window explains this; click “Open System Settings” and turn on Tessera under Privacy & Security › Device Control and Data Access (called Accessibility before macOS 27). If it isn't listed, click + and choose Tessera in Applications. The window changes to “All set” by itself.

### Updating

Download the new zip, quit Tessera, replace the old `Tessera.app` in Applications with the new one and open it. No new permission is needed.

> Why not: release builds are signed ad hoc rather than with a paid developer certificate, and each build has a different signature hash. So Tessera's signature says to identify it by its bundle ID, `io.github.maxiaoyancn.tessera`, and macOS records the permission against that, which later versions also match. The trade-off: any other program claiming the same bundle ID would get the same permission. Downloading only from this repository's Releases avoids that.
>
> If shortcuts and dragging stop working after an update, run `tccutil reset Accessibility io.github.maxiaoyancn.tessera` in Terminal to clear the old permission record, then open Tessera and grant permission once.

## FAQ

**Why does Tessera need Device Control and Data Access (Accessibility) permission?**
macOS only lets apps with this permission move and resize other apps' windows; every window manager needs it. Tessera uses it only to read and set window positions and sizes. It doesn't read window contents and doesn't go online.

**Can I use it alongside another window manager?**
Better not: both would grab the same shortcuts and react to the same drags. Also, since macOS 15 macOS can tile windows dragged to a screen edge; if that's on, it competes with Tessera's dragging. Turn one of them off in System Settings › Desktop & Dock › Windows.

**Why doesn't a window fill half the screen?**
Some apps set a minimum window width, which can be wider than half of a small screen. Tessera then keeps the window against the target's screen edge so it doesn't run off the screen.

**Can it move windows to another desktop (Space)? What about full-screen windows?**
No to both. macOS has no public API for third-party apps to move windows between Spaces, and Tessera leaves full-screen windows alone.

**Shortcuts don't work?**
Open the menu bar icon and look for “Permission Needed”; if it's there, grant permission as described above. If an app is in Excluded Apps, Tessera leaves your shortcuts to it while it's in front.

## Automation

Open these links with `open -g` (`-g` keeps Tessera in the background) to drive Tessera from scripts, Raycast or Alfred:

```bash
open -g "tessera://perform?action=leftHalf"      # the 29 actions; names are in Sources/TesseraCore/LayoutAction.swift
open -g "tessera://perform?layout=Center%20Half" # a custom layout, by name
open -g "tessera://perform?workspace=Coding"     # an app workspace, by name
```

## Development

You need the full Xcode 16 or later (the Command Line Tools alone aren't enough: the SwiftUI macros used by the settings window only ship with Xcode). The first time, accept the Xcode license:

```bash
sudo /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild -license accept
```

Common commands:

```bash
# Run the unit tests with Xcode's toolchain, without changing the system default
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --scratch-path .build-xcode

# Build and install into /Applications (this Mac's architecture only, ad hoc signed)
./scripts/install.sh

# Build only; the app ends up in build/app.noindex/Tessera.app
./scripts/build-app.sh

# Regenerate the README images (settings screenshots are rendered off screen with sample data; no screen recording permission needed)
build/app.noindex/Tessera.app/Contents/MacOS/Tessera --readme-images docs/images -AppleLanguages '(en)'
build/app.noindex/Tessera.app/Contents/MacOS/Tessera --readme-images docs/images -AppleLanguages '(zh-Hans)'

# Release: build a universal binary for the version in VERSION, zip it, create a GitHub release
./scripts/release.sh

# Run the personal-info check before every push
git config core.hooksPath .githooks
```

The code has two parts:

- `Sources/TesseraCore`: pure logic with unit tests, no AppKit. Layout geometry, multi-display coordinates, the window engine, drag zones, shortcut settings, custom layouts, app workspaces, settings export/import.
- `Sources/Tessera`: the menu bar app. Reading and writing windows (Accessibility API), global shortcuts (Carbon), drag monitoring, menus, settings.

The requirements are in [docs/spec.md](docs/spec.md) (Chinese).

## License

[MIT](LICENSE)
