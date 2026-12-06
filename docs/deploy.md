# Deploy (CD)

| What | Trigger | Workflow | Goes to |
|---|---|---|---|
| Android | tag `vX.Y.Z` | `release.yml` | Play, internal testing |
| iOS | tag `vX.Y.Z` | `release.yml` | TestFlight |
| macOS | tag `vX.Y.Z` | `release.yml` | TestFlight (Mac App Store) |
| Windows | tag `vX.Y.Z` | `windows.yml` | GitHub Release (Velopack feed) |
| API + landing + web | CI green on `main` | `deploy-web.yml` | Cloudflare Worker |
| Code push | manual | `shorebird-patch.yml` | Installed store builds |

## Releasing a version

1. Bump `version:` in `pubspec.yaml` on `main` (e.g. `1.0.1+1`; the `+N` is ignored by CD).
2. `git tag v1.0.1 && git push origin v1.0.1`.
3. Actions > Release shows each platform. The build number is the run number + 100, the
   same on every platform.

To test signing without uploading: Actions > Release > Run workflow, leave **upload**
unticked. The signed AAB, IPA and PKG stay as run artifacts for 30 days.

A platform with missing secrets is skipped; the run summary lists what is missing.

## Signing

- Android: upload key from secrets, written to `android/key.properties` during the job.
- iOS/macOS: `.github/actions/apple-signing` imports the certificates into a temporary
  keychain, installs the App Store profile and writes `CISigning.xcconfig`
  (`ios/Flutter/`, `macos/Runner/Configs/`), which switches the Runner target to manual
  signing with Apple Distribution. The file is git-ignored and only exists in CI, so local
  builds keep automatic signing. Cloud signing (API key only) is not used: it drops the
  entitlements, and Associated Domains (`/j/CODE` links) would stop working.
- Profile names are fixed: `PUTS Secreto iOS App Store` and `PUTS Secreto macOS App Store`
  (also in `ios/ExportOptions.plist`). Renew the certificate and both profiles once a year
  and update the secrets.

## Secrets

All in the GitHub environment `production` (Settings > Environments), except
`KODEV_PACKAGES_TOKEN` (repository secret, also used by CI). Base64 on the Mac:
`base64 -i FILE | pbcopy`.

| Secret | What |
|---|---|
| `PLAY_SERVICE_ACCOUNT_JSON` | Google Cloud service account key (JSON text), invited in Play Console with "release to testing tracks" |
| `ANDROID_KEYSTORE_BASE64` | `~/.keystores/puts-secreto-upload.jks` in base64 |
| `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD` | Values from `android/key.properties` |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` | App Store Connect team API key (App Manager) |
| `APPLE_DIST_CERT_P12_BASE64` | Apple Distribution certificate + key (.p12) |
| `APPLE_INSTALLER_CERT_P12_BASE64` | Mac Installer Distribution certificate + key (.p12) |
| `APPLE_CERT_PASSWORD` | Password of both .p12 files |
| `IOS_PROFILE_BASE64` | App Store Connect profile `PUTS Secreto iOS App Store` |
| `MACOS_PROFILE_BASE64` | Mac App Store Connect profile `PUTS Secreto macOS App Store` |
| `SHOREBIRD_TOKEN` | Shorebird console service account API key (Developer role) |
| `CLOUDFLARE_API_TOKEN` | "Edit Cloudflare Workers" token + Account D1 Edit |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare account id |

Optional repository variable `PLAY_RELEASE_STATUS`: set it to `draft` if Play refuses
releases because the app was never rolled out on any track (default `completed`).

## Shorebird

Store builds use `shorebird release` only when `shorebird.yaml` is committed and
`SHOREBIRD_TOKEN` is set; otherwise `flutter build` (not patchable). To patch: Actions >
Shorebird patch > Run workflow on `main` once the fix is merged, pick the platform and the
release (`1.0.1+105` or `latest`).
