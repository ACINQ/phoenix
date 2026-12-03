# Dependency verification

`verification-metadata.xml` holds the sha256 checksum of every dependency (libraries, plugins, toolchains). Gradle checks each downloaded file against it, and the build fails if a file is missing from the list or doesn't match.

Signatures are not checked, only checksums. A new or updated dependency is therefore trusted when its checksum is written to this file: review the diff before committing it.

See https://docs.gradle.org/current/userguide/dependency_verification.html

## Commands

Run these from the repository root, on macOS so that the iOS targets are resolved too.

Generate the file from scratch:

```
rm -f gradle/verification-metadata.xml
./gradlew --write-verification-metadata sha256 build
```

After adding or updating a dependency, add its checksums, then review the diff:

```
./gradlew --write-verification-metadata sha256 build
```

Gradle never removes old entries. To prune the checksums of dependencies that are no longer used, generate the file from scratch.

Build without failing on verification errors (they are logged as warnings instead):

```
./gradlew --dependency-verification=lenient build
```

Disable verification entirely:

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
