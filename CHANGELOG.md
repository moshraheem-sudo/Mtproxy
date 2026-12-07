# Release Notes

## 2.0.1 (20001)

- Prepare the Flutter Android release with the existing production signing identity.
- Preserve the installed package identity and user data across same-certificate upgrades.
- Keep in-app release discovery and APK downloads restricted to trusted HTTPS GitHub origins.
- Verify downloaded package identity and signing certificate before opening Android's installer.
- Test the signed APK's direct upgrade from `2.0.0+20000` on an isolated API 37 emulator; app launch and retained settings/data passed.

### Pending after GitHub publication

- Verify update discovery from the actual GitHub HTTPS release feed.
- Verify in-app APK download and downloaded-file integrity.
- Verify the Android installer flow and resulting upgrade from `2.0.0+20000` to `2.0.1+20001`.

The in-app cycle remains pending because the isolated HTTP fixture was rejected by the app's HTTPS trust policy. No security exception was added.
