<p align="center">
  <img src="assets/branding/rabbits_logo.jpeg" alt="Rabbits logo" width="160">
</p>

# rabbits

A local-first Flutter app that tracks recurring tasks. No login. Data stays on
the device.

## Releasing

Push a branch named `releases/<semver>`:

```sh
git checkout -b releases/1.4.0
git push -u origin releases/1.4.0
```

The `Release` workflow (`.github/workflows/release.yml`) then:

1. Checks the name is a valid [semver](https://semver.org). Anything else
   fails the run.
2. Runs `flutter analyze` and `flutter test`.
3. Builds a release APK with that version as its version name.
4. Creates the GitHub release `v1.4.0` and attaches `rabbits-1.4.0.apk` and its
   SHA-256 checksum.

A version with a pre-release part, such as `1.4.0-rc.1`, is published as a
pre-release. Pushing to the same branch again rebuilds and replaces the
release.

### Signing

Without secrets, the APK is signed with the debug key. It installs, but that
key changes on each CI run, so a phone cannot update from one release to the
next. For stable signing, add these secrets to the `prd` environment
(Settings > Environments > prd > Environment secrets). The release job runs in
that environment, so repository-level secrets with the same names are not
needed. If `prd` restricts deployment branches, allow `releases/*`. Required
reviewers, if set, must approve each release before the build starts.

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The keystore file, base64 encoded: `base64 -w0 release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Key alias |
| `ANDROID_KEY_PASSWORD` | Key password |

Create a keystore with
`keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`.
Keep it out of the repository and back it up. Losing it means users cannot
update the app.

## Branding

The logo is `assets/branding/rabbits_logo.jpeg`. The icons for every platform
come from it. To change the logo, replace the files in `assets/branding` and run:

```sh
dart run flutter_launcher_icons
```

`icon_foreground.png` is the logo scaled into Android's adaptive-icon safe
zone. The status-bar notification icon is a white silhouette of the logo in
`android/app/src/main/res/drawable-*/ic_notification.png`.
