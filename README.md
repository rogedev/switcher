# Switcher

A free, open-source window switcher for macOS.

![Switcher in Window Previews mode, showing thumbnails of open windows](docs/screenshot.png)

Hold **⌥ Option** and tap **Tab** to see your open windows, keep tapping to cycle, and release
**⌥** to switch. A quick **⌥ Tab** takes you to the previous window. Requires macOS 13 or later; runs on Apple Silicon and Intel.

## Install

1. Download the latest `Switcher.zip` from
   [Releases](https://github.com/rogedev/switcher/releases) and unzip it.
2. Drag **Switcher.app** to your **Applications** folder.
3. Clear the macOS security warning. Switcher isn't signed with a paid Apple Developer
   certificate, so macOS blocks the first launch. Either run:

   ```bash
   xattr -dr com.apple.quarantine /Applications/Switcher.app
   ```

   or try to open the app, then go to **System Settings → Privacy & Security** and click
   **Open Anyway**.
4. Open Switcher. Its icon appears in the menu bar.
5. Grant **Accessibility** when asked. The shortcut starts working within a second or so.

## Use

| Input | Action |
|---|---|
| **⌥ Tab** | Open the switcher, then cycle forward |
| **⌥ ⇧ Tab** | Cycle backward while the switcher is open |
| **→ ↓** / **← ↑** | Next / previous window |
| **Release ⌥** or **Return** | Switch to the selected window |
| **Click** a window | Switch to that window |
| **Escape** | Cancel |

If you change the shortcut to **⌘ Tab**, use Command instead of Option throughout.

The switcher lists windows on the current Space, plus minimized windows, which are restored
when you select them.

## Settings

Click the menu bar icon to change these. Your choices are remembered between launches.

| Setting | Options | Notes |
|---|---|---|
| **Shortcut** | `⌥ Tab` (default), `⌘ Tab` | `⌘ Tab` replaces the macOS app switcher while Switcher is running |
| **Display** | `App Icons` (default), `Window Previews` | Previews need Screen Recording |

## Permissions

| Permission | Why | When it's asked |
|---|---|---|
| **Accessibility** | Detect the shortcut, list windows and focus the one you pick | First launch (required) |
| **Screen Recording** | Show window thumbnails | First time you choose **Window Previews** (optional) |

Both are under **System Settings → Privacy & Security**; Screen Recording is listed there as
**Screen & System Audio Recording** on recent macOS versions.

## Troubleshooting

- **The shortcut does nothing.** Open the menu bar icon and check that it says
  *Accessibility: Enabled*. If not, click **Grant Accessibility…**.
- **Previews show icons instead of thumbnails.** Check that the menu says *Screen Recording:
  Enabled*. macOS may need you to quit and reopen Switcher once after granting it. Minimized
  windows always show an icon.

## Contributing

- [CONTRIBUTING.md](CONTRIBUTING.md): build, test and release
- [docs/architecture.md](docs/architecture.md): how the app works
- [AGENTS.md](AGENTS.md): rules for AI coding agents

## License

MIT
