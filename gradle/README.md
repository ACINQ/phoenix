# Dependency verification

`verification-metadata.xml` holds the sha256 checksum of every dependency (libraries, plugins, toolchains). Gradle checks each downloaded file against it, and the build fails if a file is missing from the list or doesn't match.

Signatures are not checked, only checksums. A new or updated dependency is therefore trusted when its checksum is written to this file: review the diff before committing it.

See https://docs.gradle.org/current/userguide/dependency_verification.html

## Process

Run this command from the repository root, on macOS so that the iOS targets are resolved too.

```
./gradlew --write-verification-metadata sha256 build
```

After adding or updating a dependency, this command will add the relevant hashes to the file. Review the diff.

Old entries are not removed. To prune them, generate the file from scratch.

Gradle only writes the checksums of files it downloads, not of files already in `~/.gradle`. With a warm cache, entries can be missing. Refresh the dependencies when writing the checksums:

```
./gradlew --refresh-dependencies --write-verification-metadata sha256 build
```

`aapt2` has one jar per platform and only the current one is written: the file needs the `osx`, `linux` (Docker on x86_64) and `linux_arm64` (Docker on arm64) jars.

### Skip build failure

```
./gradlew --dependency-verification=lenient build
```

Failure will be logged as warning instead.

### Disable verification entirely

```
./gradlew --dependency-verification=off build
```

## Trusted artifacts

Some files are not checked, see `<trusted-artifacts>` in `verification-metadata.xml`. These rules are written by hand: keep them when generating the file from scratch.

- `-sources.jar` and `-javadoc.jar` files, which the IDE downloads but the build never uses.
- The Gradle sources zip (`gradle-<version>-src.zip`), which the IDE downloads.
- ACINQ snapshots (`fr.acinq` groups, `-SNAPSHOT` versions), whose checksum changes with every publish. This makes it possible to build against a lightning-kmp snapshot, but such a dependency is not verified at all: a release must never use a snapshot.

```xml
<trusted-artifacts>
   <trust file=".*-javadoc[.]jar" regex="true"/>
   <trust file=".*-sources[.]jar" regex="true"/>
   <trust group="gradle" name="gradle" file="gradle-.*-src[.]zip" regex="true"/>
   <trust group="fr[.]acinq([.].*)?" version=".*-SNAPSHOT" regex="true"/>
</trusted-artifacts>
```
