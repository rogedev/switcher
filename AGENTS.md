# Agent rules

Switcher is a macOS 13+ menu bar window switcher: Swift, AppKit, no third-party dependencies.

Read before changing the related area:

- [docs/architecture.md](docs/architecture.md): components, control flow and why the code is
  the way it is. Read it before changing anything in `Switcher/`.
- [CONTRIBUTING.md](CONTRIBUTING.md): build, test, manual checks and release.

## Commands

```bash
xcodegen generate            # after editing project.yml or adding/renaming/deleting files
xcodebuild test -project Switcher.xcodeproj -scheme Switcher \
  -destination 'platform=macOS' CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=YES
scripts/dev-build.sh --run   # needs scripts/setup-dev-signing.sh to have been run once
```

These need macOS and Xcode. On any other system you can't build or test: say so in your
summary, and leave verification to CI. CI runs on pull requests and on pushes to `main`, not on
other branch pushes.

## Constraints

- Never edit `Switcher.xcodeproj`; it is generated. Edit `project.yml`.
- Guard any API newer than macOS 13 with `#available`, and keep a working fallback.
- Never call `CGWindowListCreateImage` on macOS 14+; it leaks WindowServer resources.
- Keep work in the `GlobalHotkey` event tap callback, including the closures it calls, short.
  macOS disables slow taps.
- Icon mode must never request or depend on Screen Recording.
- When an app's Accessibility query fails, keep its windows in the list. Don't tighten this
  filter to hide popups.
- Update AppKit views on the main thread. ScreenCaptureKit calls back on other threads.
- `HotkeyModifier` and `DisplayMode` raw values are saved in users' preferences. Renaming one
  silently resets that setting.
- Don't add dependencies, entitlements or permissions without asking.

## Conventions

- 2-space indentation, lines up to about 100 columns. There is no formatter or linter; match
  the surrounding code and don't reformat lines you aren't changing.
- Components talk through closures wired in `AppDelegate`, not by referencing each other.
- Comments explain why, usually a macOS quirk. Keep existing ones accurate.
- Commit subjects are short and imperative, e.g. "Filter out tooltip windows".

## Before you finish

- Add or update tests for logic that doesn't need system permissions. Tests that touch
  `UserDefaults` must save and restore the existing values, as `SettingsTests` does.
- For keyboard, window listing, capture or focus changes, list which manual checks from
  `CONTRIBUTING.md` you did and didn't run. Passing unit tests don't cover these.
- Update `README.md` for user-visible changes and `docs/architecture.md` for design changes.
- Don't push tags. A `v*` tag publishes a release.
