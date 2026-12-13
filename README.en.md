# Tessera

[中文](README.md)

Tessera is a small macOS menu bar app that snaps windows into halves, quarters, thirds, two-thirds, four columns, sixths and more, with the keyboard or by dragging. It works well on ultrawide screens and with several displays.

- 29 actions, each with a default shortcut you can change or clear
- Several displays: press the same shortcut again on an edge-snapped window to push it to the next display
- Drag a window to a screen edge or corner to snap it, with a translucent preview; hold ⇧ while dragging for sixths and columns
- Custom layouts: pick an area on a 12×6 grid or type percentages, then name it and give it a shortcut
- App workspaces: put several apps on given displays and spots in one go, opening apps that aren't running
- Adjustable window gaps and drag behavior; export and import your settings
- Pick a layout from the menu bar; exclude apps; open at login; English and Chinese, following the system language
- Uses only Apple frameworks: no third-party code, no network access, no data collection

## Requirements

- macOS 14 (Sonoma) or later
- A Mac with Apple silicon or an Intel processor

## Install

1. Download the latest `Tessera-<version>.zip` from [Releases](../../releases), unzip it and move `Tessera.app` to Applications.
2. macOS blocks it the first time you open it, because the app isn't notarized by Apple. Either:
   - open System Settings › Privacy & Security, find the message about Tessera near the bottom and click “Open Anyway”; or
   - run this in Terminal:
     ```bash
     xattr -dr com.apple.quarantine /Applications/Tessera.app
     ```
3. Give Tessera permission as described below.

### Updating

Download the new zip, quit Tessera, replace the old `Tessera.app` in Applications with the new one and open it. No new permission is needed.

Why not: release builds are signed ad hoc rather than with a paid developer certificate, and each build has a different signature hash. So Tessera's signature says to identify it by its bundle ID, `io.github.maxiaoyancn.tessera`, and macOS records the permission against that, which later versions also match. The trade-off: any other program claiming the same bundle ID would get the same permission. Downloading only from this repository's Releases avoids that.

If shortcuts and dragging stop working after an update (for example, coming from a test build older than v0.1.0), clear Tessera's old permission record in Terminal, then open Tessera and grant permission once:

```bash
tccutil reset Accessibility io.github.maxiaoyancn.tessera
```

## Grant permission

Tessera needs permission to control your Mac to move and resize other apps' windows. Only you can turn it on, in System Settings:

1. The first time you open Tessera, a window explains this. Click “Open System Settings”.
2. Under Privacy & Security › Device Control and Data Access (called Accessibility before macOS 27), turn on Tessera. If it isn't listed, click + and choose Tessera in Applications.
3. Go back to the window. It changes to “All set” by itself; no restart needed.

## Usage

### Shortcuts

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

**Pushing to the next display**: when a window already fills a layout at a screen edge, pressing the same shortcut again moves it to the neighboring display in that direction, mirrored. For example, Left Half again (⌃⌥←) moves it to the right half of the display on the left; Right Third again (⌃⌥G) moves it to the left third of the display on the right. Displays stacked vertically work the same way (Top Half again, ⌃⌥↑). Corner layouts look left or right first, then up or down. On the outermost display nothing happens. You can turn this off in Settings.

To change a shortcut: menu bar icon › Settings… › Shortcuts. Click a field and press the new combination; Esc cancels; Delete or the × next to the field clears it. A shortcut must include ⌃, ⌥ or ⌘. If another action already uses it, Tessera tells you which and doesn't assign it.

### Dragging

Drag a window by its title bar to:

| Drag to | Result |
|---|---|
| A corner | That quarter |
| The middle of the left / right edge | Left / right half |
| The upper / lower part of the left or right edge | Top / bottom half |
| The top edge | Maximize |
| The left / middle / right part of the bottom edge | Left / center / right third |
| Where two thirds meet on the bottom edge | Left / right two thirds |
| Anywhere, holding ⇧ | A 3×2 grid appears; drop in a cell for that sixth |
| The bottom edge, holding ⇧ | Four columns; drop on one for that column |

Move away from these areas and the preview disappears; releasing then leaves the window where it is. When you drag a snapped window away, it goes back to its earlier size (you can turn this off in Settings).

### Custom layouts

Settings… › Custom Layouts › +: drag across the 12×6 grid to pick an area, or type the left, top, width and height as percentages (of the screen area left after the menu bar and Dock). Give it a name and a shortcut, and it shows up under Custom Layouts in the menu bar.

### App workspaces

Put several apps on given displays and spots in one go. For example, “Coding”: VS Code on the left two-thirds of the main display, Chrome on the right third, Slack on the other display.

- Arrange your windows, then click “Save Current Arrangement” in Settings… › App Workspaces. Tessera records which display and spot the front window of each open app is in.
- You can also edit each rule: pick the app, the display and the spot (one of the 29 layouts or a custom layout).
- Apply a workspace from App Workspaces in the menu bar, or with its shortcut. Apps that aren't running are opened first (Tessera waits up to 15 seconds for a window). Only each app's front window is moved. If a recorded display isn't connected, the window goes to the main display.

### Settings

Menu bar icon › Settings…:

- **General**: permission status, pushing to the next display, window gap, open at login, export / import settings
- **Dragging**: drag snapping, restoring the size when dragging out, a key to hold for snapping, edge sensitivity, preview color and opacity
- **Shortcuts**: change, clear, restore defaults
- **Custom Layouts**, **App Workspaces**: see above
- **Excluded Apps**: while one of these apps is in front, Tessera leaves your shortcuts to it, and dragging its windows doesn't snap them (useful for games and remote desktop apps)

### Automation

Open these links with `open -g` (`-g` keeps Tessera in the background) to drive Tessera from scripts, Raycast or Alfred:

```bash
open -g "tessera://perform?action=leftHalf"      # the 29 actions; names are in Sources/TesseraCore/LayoutAction.swift
open -g "tessera://perform?layout=Center%20Half" # a custom layout, by name
open -g "tessera://perform?workspace=Coding"     # an app workspace, by name
```

## Notes

- Don't run another window manager at the same time; both would grab the same shortcuts and react to drags.
- Since macOS 15, macOS can tile windows dragged to a screen edge. If that's on, it competes with Tessera's dragging; turn one of them off (System Settings › Desktop & Dock › Windows).
- Full-screen windows are left alone. Windows can't be moved to another desktop (Space); macOS has no public API for it.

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

# Build only; the app ends up in build/Tessera.app
./scripts/build-app.sh

# Release: build a universal binary for the version in VERSION, zip it, create a GitHub release
./scripts/release.sh

# Run the personal-info check before every push
git config core.hooksPath .githooks
```

The code has two parts:

- `Sources/TesseraCore`: pure logic with unit tests, no AppKit. Layout geometry, multi-display coordinates, the window engine, drag zones, shortcut settings.
- `Sources/Tessera`: the menu bar app. Reading and writing windows (Accessibility API), global shortcuts (Carbon), drag monitoring, menus, settings.

The requirements are in [docs/spec.md](docs/spec.md) (Chinese).

## License

[MIT](LICENSE)
