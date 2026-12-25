# Contributing

For how the code fits together, see [docs/architecture.md](docs/architecture.md).

## Set up

You need macOS 13+, Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.40+:

```bash
brew install xcodegen
xcodegen generate
```

`Switcher.xcodeproj` is generated from `project.yml` and git-ignored. Change build settings in
`project.yml`, not in Xcode, and rerun `xcodegen generate` after editing it or after adding,
renaming or deleting a source file.

## Build and run

macOS ties permission grants to the app's code signature. Ad-hoc signatures change on every
build, which resets Accessibility and Screen Recording. To keep your grants across rebuilds,
create a stable local signing identity once:

```bash
scripts/setup-dev-signing.sh
```

This adds a dedicated `switcher-signing.keychain` holding a self-signed certificate. The script
needs an `openssl` that supports `pkcs12 -legacy` (OpenSSL 3); if yours rejects that flag, install
`openssl@3` with Homebrew and put it first on your `PATH`.

Then build, sign and relaunch the app with:

```bash
scripts/dev-build.sh --run
```

Other commands:

| Command | Result |
|---|---|
| `scripts/dev-build.sh` | Dev-signed Release build, without launching |
| `make build` | Universal, ad-hoc signed Release build in `DerivedData/` |
| `make package` | The same build, zipped as `Switcher.zip` |
| `make clean` | Deletes `DerivedData/`, the generated project and the zip |

## Test

This is what CI runs on every pull request and every push to `main`:

```bash
xcodegen generate
xcodebuild test -project Switcher.xcodeproj -scheme Switcher \
  -destination 'platform=macOS' CODE_SIGN_IDENTITY="-" CODE_SIGNING_ALLOWED=YES
```

Unit tests cover settings, selection logic and thumbnail sizing. Event taps, Accessibility
queries, screen capture and focusing have no automated tests, so check these by hand when you
touch them:

- [ ] Open, cycle both ways, commit by releasing the modifier, cancel with Escape
- [ ] A quick tap switches to the previous window, and a second one switches back
- [ ] Both shortcuts (⌥ Tab and ⌘ Tab) and both display modes
- [ ] Several windows of one app, and a minimized window
- [ ] A Chromium browser with a tooltip or popup showing: it must not appear as a window
- [ ] For capture changes, macOS 14+ and macOS 13 if you can; they use different code paths

## Release

Pushing a `v*` tag runs `.github/workflows/release.yml`, which builds, packages and publishes a
GitHub release with generated notes. The workflow doesn't run the tests, so wait for CI to pass
on `main` first.

1. Set `CFBundleShortVersionString` and increment `CFBundleVersion` in `Info.plist`, and merge.
   The workflow doesn't derive them from the tag.
2. Tag the commit on `main` and push the tag:

   ```bash
   git tag -a vX.Y.Z -m "vX.Y.Z"
   git push origin vX.Y.Z
   ```

`Makefile` and `release.yml` each contain the build and package commands. Keep them in sync.
