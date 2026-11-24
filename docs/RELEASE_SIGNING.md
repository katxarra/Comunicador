# Android release signing

The app's release APK is signed locally in GitHub Actions. The keystore and passwords must never be committed to this repository.

## 1. Create the permanent upload key

Run this once on a trusted computer with JDK 17 or newer:

```bash
keytool -genkeypair -v \
  -keystore comunicador-upload.jks \
  -alias comunicador \
  -keyalg RSA -keysize 4096 -validity 10000
```

Choose strong passwords and keep at least two secure offline backups of the `.jks` file. Losing this key can prevent future updates from installing over this signed build. Do not share the keystore or passwords in chat, issues, commits, or screenshots.

## 2. Add GitHub Actions secrets

In the repository, open **Settings → Secrets and variables → Actions → New repository secret** and create:

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded contents of `comunicador-upload.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | `comunicador` (or the alias you chose) |
| `ANDROID_KEY_PASSWORD` | Key password |

Create the Base64 value without adding line breaks:

Linux:
```bash
base64 -w 0 comunicador-upload.jks
```

macOS:
```bash
base64 < comunicador-upload.jks | tr -d '\\n'
```

Paste the output directly into the secret value. Never commit the Base64 output: it is the private key in encoded form.

## 3. Build the signed release

After all four secrets are configured, open **Actions → Android Kotlin Compose checks → Run workflow** on the release branch. The workflow runs the tests and debug checks, builds `assembleRelease`, verifies the APK signature and confirms that the packaged APK still has no Internet permission and includes the offline voice model.

The artifact is named `comunicador-0.2.0-release` and includes `app-release.apk` plus its SHA-256 checksum.

## Notes

- Application ID remains `com.katxarra.comunicador`, so a correctly signed update can update an installation signed with the same key.
- Version is `0.2.0` / version code `2`.
- A release signature does not guarantee that Google Play Protect will suppress its warning. Play Protect reputation and distribution review are separate from APK signing.
- Do not uninstall an existing app containing user boards or photos before verifying backup and update behavior.
