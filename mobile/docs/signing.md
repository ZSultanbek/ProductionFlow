# Signing (R42)

Release builds are signed with an upload key that is **not** in the repository.

- The keystore is a `.jks` file outside the repository. `*.jks`, `*.keystore` and `android/key.properties` are
  in `.gitignore` and have never been committed: `git log --all --diff-filter=A --name-only | grep -E "jks|keystore|key.properties"` prints nothing.
- `android/key.properties` (gitignored) tells Gradle where the keystore is:

  ```
  storePassword=…
  keyPassword=…
  keyAlias=upload
  storeFile=/absolute/path/to/upload-keystore.jks
  ```

- `android/app/build.gradle.kts` reads that file into `signingConfigs.release`. Without it a release build
  fails at signing, on purpose: a release signed with the debug key must not leave the machine.
- Check what an APK was signed with (`keytool -printcert -jarfile` does not work for APKs with minSdk 24 or
  higher, they carry only the v2 signature):

  ```
  ~/Library/Android/sdk/build-tools/*/apksigner verify --print-certs build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
  ```

  For `releases/1.1.0+2/productionflow-1.1.0-arm64.apk` it prints:

  ```
  Signer #1 certificate DN: CN=Magzum, OU=Mobile Development, O=KBTU, L=Almaty, C=KZ
  Signer #1 certificate SHA-256 digest: e96c993ee5e564e3512f0a2fb81c98864ebc09026c036da46d321e047ad9607a
  ```

- Whoever builds the release needs the keystore and its passwords. They are shared outside git, and a copy is
  kept off the laptop: a lost upload key means no more updates under the same signature.
