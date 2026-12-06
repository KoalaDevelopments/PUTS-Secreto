# Updates outside the stores

| Platform | How it updates | What a fast update can change |
|---|---|---|
| Android, iOS, macOS (stores) | Shorebird code push | Dart code only |
| Windows | Velopack installer + self-updater | Everything (it installs a full new build) |
| Web | Each deploy is the new version | Everything |

The app code is in `lib/core/updates/` (`AppUpdater`) and the button in
`lib/ui/widgets/update_button.dart`. Both only act in release builds.

## Windows (Velopack)

The app checks the feed at start, every hour and when it comes back to the
foreground. When a newer version exists it downloads it in the background,
checks size and SHA-256, and shows **Atualizar** at the top right. A click
hands the package to `Update.exe`, closes the app, installs and reopens it.

Releasing:

1. Bump `version:` in `pubspec.yaml` (keeps local builds in step).
2. Tag and push: `git tag v1.1.0 && git push origin v1.1.0`.
3. `.github/workflows/windows.yml` builds, packs with `vpk` and publishes the
   GitHub Release `v1.1.0` with `PutsSecreto-win-Setup.exe`, the full package
   and `releases.win.json`. Installed apps pick it up on their next check.

Download link for new installs (landing page):
`https://github.com/KoalaDevelopments/PUTS-Secreto/releases/latest/download/PutsSecreto-win-Setup.exe`

Notes:

- Versions must go up (semver). A tag with a lower version is ignored.
- The installer is unsigned, so Windows SmartScreen shows "Windows protected
  your PC": testers click **More info**, then **Run anyway**. A code signing
  certificate removes it (vpk `--signParams` or `--azureTrustedSignFile`).
- Don't change `--packId PutsSecreto`: it is the install folder
  (`%LocalAppData%\PutsSecreto`) and the taskbar id in
  `windows/runner/main.cpp`.
- The Dart client follows the Velopack protocol for full packages (no
  deltas) pinned to `VPK_VERSION` in the workflow. When bumping vpk, check
  `Update.exe apply`'s arguments and the `releases.<channel>.json` format.

## Android, iOS, macOS (Shorebird)

A patch downloads in the background and runs from the next cold start. The app
shows **Atualizar** when one is waiting; a tap explains to close and reopen,
since store apps can't restart themselves.

A patch can't change native code, add a plugin with native code, change
assets or the Flutter version. Those need a new store release. Stores allow
this as long as a patch doesn't change what the app is for.

One-time setup, on the Mac:

1. Install: `curl --proto '=https' --tlsv1.2 https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh -sSf | bash`
2. `shorebird login`
3. In the repo: `shorebird init`. It creates `shorebird.yaml` (with the
   `app_id`) and adds it to the assets in `pubspec.yaml`. Commit both.
4. `shorebird flutter versions list` must list the Flutter version CI uses
   (3.50.2).

Releases go through Shorebird instead of `flutter build`; only these builds
can receive patches:

```sh
shorebird release android --flutter-version=3.50.2   # AAB in build/app/outputs/bundle/release/
shorebird release ios --flutter-version=3.50.2       # IPA in build/ios/ipa/, upload with Transporter
shorebird release macos --flutter-version=3.50.2
```

Patching a release already in the stores:

```sh
shorebird patch android --release-version=1.0.0+3
shorebird patch ios --release-version=1.0.0+3
```

`shorebird patch` warns when the diff touches native code or assets; stop
there and make a store release instead.

The Android build that is in Play internal testing today was made with
`flutter build`, so it can't be patched: the next upload should come from
`shorebird release android`.
