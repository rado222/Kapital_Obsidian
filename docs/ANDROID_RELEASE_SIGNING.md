# Android release signing

Kapital no longer signs production Release APKs with Android's shared debug key. Release tasks fail closed until a private upload keystore is supplied.

## 1. Create a private upload keystore

Run this on a trusted computer and keep the resulting file in a secure backup:

```bash
keytool -genkeypair -v \
  -keystore kapital-release.jks \
  -storetype JKS \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -alias kapital-release
```

Keep the keystore and both passwords private. Do not commit the keystore, key properties, or passwords to Git.

## 2. Add GitHub Actions secrets

In the repository, open **Settings → Secrets and variables → Actions** and add:

| Secret | Value |
|---|---|
| `KAPITAL_RELEASE_KEYSTORE_BASE64` | Base64-encoded contents of `kapital-release.jks` |
| `KAPITAL_RELEASE_STORE_PASSWORD` | Keystore password |
| `KAPITAL_RELEASE_KEY_ALIAS` | `kapital-release` (or the alias chosen above) |
| `KAPITAL_RELEASE_KEY_PASSWORD` | Password for the key |

On macOS, the base64 value can be produced with:

```bash
base64 -i kapital-release.jks | tr -d '\n'
```

On Linux:

```bash
base64 -w 0 kapital-release.jks
```

Paste the output directly into the GitHub secret. Do not place it in a source file or commit it.

## 3. Build behavior

- Pull Requests run static analysis, tests, and a **debug** APK build. They do not receive release signing secrets.
- Pushes to `main` / `master` and manual workflow runs attempt a signed Release APK build.
- The workflow decodes the keystore into the ignored path `android/app/kapital-release.jks`.
- Gradle reads `KAPITAL_RELEASE_KEYSTORE_PATH`, `KAPITAL_RELEASE_STORE_PASSWORD`, `KAPITAL_RELEASE_KEY_ALIAS`, and `KAPITAL_RELEASE_KEY_PASSWORD`. Release tasks fail if the configuration is incomplete.

The keystore is the long-term identity used to update the Android app. Store it securely and keep an offline backup. Losing it may prevent publishing updates under the same signing identity.
