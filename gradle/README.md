# Dependencies verification

Trusting a key means we'll trust anything a publisher signs *within* this group, instead of verify the checksum per-version.

After adding a new dependency or bumping a version, run the following command to update the existing verification-metadata file, then review the diff.

```
./gradlew --write-verification-metadata pgp,sha256 --export-keys build
```

If need be, the keyring may be refreshed. First set `<key-servers enabled="false"/>` to `true` and run:

```
./gradlew --write-verification-metadata pgp,sha256 --export-keys --refresh-keys build
```

Lenient verification:

```
./gradlew --dependency-verification=lenient build  
```


More:
https://docs.gradle.org/current/userguide/securing_dependencies.html#sub:verification-metadata
https://android.googlesource.com/platform/frameworks/support/+/refs/heads/androidx-main/gradle/verification-keyring.keys