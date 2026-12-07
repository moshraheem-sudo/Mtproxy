# Release Notes

## 2.0.1 (20003)

- Fix `apk_downgrade_blocked` at its root: downloaded updates are verified by Android `versionCode`, so a higher build that keeps the same version name (2.0.1 → 2.0.1) installs normally, while real downgrades remain blocked.
- Add an automatic update dialog above the main screen when a newer release exists, with current/new version, size, release highlights, live progress, speed and percentage.
- Provide Download, Later, Cancel, Retry and Install actions; the verified APK always opens Android's official installer.
- Show the installed and available `version+build` and translate every update error into Arabic and English.
- Verify the published APK size and SHA-256 when the feed provides them, discard stale downloads for superseded builds, and send at most one notification per new version.
- Never offer an install for an unknown or already-installed build; the ready state is cleared after a successful update so the card cannot contradict the up-to-date status.
- Check for updates on launch, periodically while enabled, and on app resume; keep the fixed latest-production-release source on GitHub and refresh `version.json` from the verified APK during publishing.

## 2.0.1 (20002)

- Fix the Install Update button: the downloaded APK is verified, then Android's official package installer opens immediately without freezing the app.
- Name downloaded APKs after the target version and build, for example `TeleProxy-2.0.1+20002.apk`, instead of the installed version.
- Remove contradictory update states: the install action is hidden when the downloaded build is already installed, and stale download state is cleared on startup and after release checks.
- Keep downloads, notifications, the download folder shortcut, integrity and signing verification, and all existing features unchanged.
- Bump the Android build number to 20002 so devices on 2.0.1 (20001) can update.

## 2.0.1 (20001) — release candidate

- Prepare the Flutter Android release candidate with the existing production signing identity.
- Preserve the installed package identity and user data across same-certificate upgrades.
- Keep in-app release discovery and APK downloads restricted to trusted HTTPS GitHub origins.
- Verify downloaded package identity and signing certificate before opening Android's installer.
- Test the signed APK's direct upgrade from `2.0.0+20000` on an isolated API 37 emulator; app launch and retained settings/data passed.

### Pending after GitHub publication

- Verify update discovery from the actual GitHub HTTPS release feed.
- Verify in-app APK download and downloaded-file integrity.
- Verify the Android installer flow and resulting upgrade from `2.0.0+20000` to `2.0.1+20001`.

The in-app cycle remains pending because the isolated HTTP fixture was rejected by the app's HTTPS trust policy. No security exception was added. This candidate has not been published.
