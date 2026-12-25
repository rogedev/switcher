# Architecture

Switcher is a menu bar app (`LSUIElement`, no Dock icon) written in Swift and AppKit, with no
third-party dependencies. `main.swift` starts `AppDelegate`, which owns every other component
and connects them with closures. Components don't reference each other's instances.

## Components

| File (`Switcher/`) | Responsibility |
|---|---|
| `AppDelegate.swift` | Wiring, showing and hiding the panel, Screen Recording and relaunch prompts |
| `GlobalHotkey.swift` | Keyboard event tap and the open/cycle/commit/cancel state |
| `WindowManager.swift` | Lists windows (`getWindows`) and focuses one (`focus`); defines `WindowInfo` |
| `ThumbnailCapture.swift` | Window screenshots, downsampling and the thumbnail cache |
| `SwitcherPanel.swift` | Borderless, non-activating floating panel |
| `SwitcherView.swift` | Tile layout, panel sizing and selection |
| `WindowTileView.swift` | Draws one tile in either display mode |
| `StatusBarController.swift` | Menu bar icon and menu |
| `Settings.swift` | `UserDefaults`-backed shortcut and display mode |
| `Permissions.swift` | Accessibility and Screen Recording checks and requests |

## What happens on ⌥ Tab

1. `GlobalHotkey` sees Tab with the modifier held, consumes the event and calls `onActivate`.
2. `AppDelegate.showSwitcher` remembers the frontmost app and asks `WindowManager` for windows.
3. `SwitcherView` builds the tiles. The second window is selected if the first is the one in use,
   so a quick tap switches to the previous window; otherwise the first is selected. The panel is
   sized and centred on the screen containing the mouse.
4. In preview mode on macOS 14+, missing thumbnails are captured asynchronously and filled in as
   they arrive.
5. Further Tab or arrow presses cycle the selection.
6. Releasing the modifier, pressing Return or clicking a tile hides the panel and calls
   `WindowManager.focus`. Escape hides it and reactivates the remembered app.

## Design notes

### Keyboard handling

A session-level `CGEvent` tap is used because consuming Tab is what suppresses the native ⌘ Tab
switcher. Creating the tap fails without Accessibility, so `AppDelegate` retries every second
until it succeeds; no relaunch is needed after granting permission.

The callback runs on the main run loop. macOS disables a tap whose callback is too slow, and
`GlobalHotkey` re-enables it when that happens.

### Listing windows

Neither system API is enough alone, so `getWindows` combines two:

- **`CGWindowListCopyWindowInfo`** gives on-screen windows in front-to-back order, but includes
  tooltips and popups, and omits minimized windows.
- **Accessibility (AX)** identifies real windows and finds minimized ones, but has to be queried
  app by app.

The private function `_AXUIElementGetWindow` maps an AX element to its `CGWindowID` so the two
lists can be joined. The filters are:

- Regular apps only, excluding Switcher itself; layer 0; larger than 50×50 points.
- The window must be in the app's AX list, have the standard subrole (or report none) and have a
  close button. The close button check removes Chromium's popup sub-windows.
- If an app's AX query fails, its windows are **kept**. Showing an extra popup is better than
  hiding a real window.

Each app's AX element has a 0.25 s messaging timeout so that a hung app can't stall the switcher
for long. Minimized windows are appended last.

### Thumbnails

- **macOS 14+** uses ScreenCaptureKit. `captureAsync` fetches the shareable content once and
  reuses it for every window.
- **macOS 13** uses `CGWindowListCreateImage` synchronously. It is deprecated and leaks
  WindowServer Mach ports when called often, so it must not run on 14+.

Captures fit within 440×280 and keep the window's aspect ratio, because preview tiles are sized
from that same ratio and a mismatch shows as gaps. Images are cached for 3 seconds, for up to 40
windows, and entries for windows no longer listed are dropped each time the switcher opens.

### Panel

The panel is non-activating, so opening it doesn't take focus from the current app, and it joins
all Spaces, including full-screen ones.

### Permissions

Icon mode is the default because it needs only Accessibility. Screen Recording is requested only
when the user chooses Window Previews. If it is still missing when they choose it again,
Switcher offers to relaunch, since macOS may not apply the grant to a running process.
