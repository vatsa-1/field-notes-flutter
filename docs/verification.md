# Verification results

Verified locally on **21 December 2026**, using Flutter **3.41.9**, Dart **3.11.5**, and macOS. This records actual runs, separately from the checks configured in CI.

| Check | Result |
| --- | --- |
| `./scripts/check.sh` | Passed: formatting, strict analysis, 29 unit/widget tests, coverage summary |
| `flutter build web --no-pub --no-web-resources-cdn` | Passed; local renderer assets included |
| `flutter build ios --simulator --no-codesign --no-pub` | Passed for the final app |
| Native integration test on iPhone 17 Pro / iOS 26.5 | Passed: offline UI save, real database close/reopen, preserved ID/note, successful retry |
| `flutter build apk --debug --no-pub` | Passed; debug APK produced (ARMv7, ARM64, x86-64) |
| `./gradlew --offline assembleDebug` | Passed using the completed local dependency cache |
| Clean reviewer ZIP extraction | Offline dependency resolution and strict analysis passed |
| Hosted GitHub Actions | Workflow prepared locally; upload blocked by missing `workflow` permission. Source published separately; hosted CI has not run. |

The initial Android build encountered a Maven TLS handshake failure for one Kotlin compiler artifact. The official artifact was fetched over verified HTTPS, checked against Maven’s published checksum, and cached; the retry and subsequent offline build passed. No TLS settings were weakened. The Android build emits Gradle/Kotlin tooling deprecation warnings; these are not build failures and the pinned Gradle 8.14 toolchain succeeds.

## Measured line coverage

From the final unit/widget test run (native integration coverage is not combined):

| Layer | Covered lines | Percentage |
| --- | ---: | ---: |
| Domain | 44 / 44 | 100.0% |
| Application | 129 / 153 | 84.3% |
| Data | 49 / 55 | 89.1% |
| Presentation | 337 / 420 | 80.2% |
| App/core | 33 / 79 | 41.8% |

Startup/platform wiring is intentionally not hidden in the overall number; the native test separately exercises platform storage. Coverage demonstrates execution, not correctness of every possible state.

## Browser verification

The release web build was opened on the same origin as the earlier version. The existing `Corner General Store` record, note, and synced state remained readable after the architecture refactor. Checked History, note search, outcome filtering/removal, visit details, and the report-copy confirmation. The report's filtered content is asserted by unit tests.

Inspected phone-width and 1280 × 900 desktop layouts, visit details, and the sync center. Unit/widget checks also cover a 320 × 740 viewport at 150% text scale across dashboard and form.

The screenshots below contain only synthetic demo data entered during verification.

![Desktop dashboard](preview-desktop.png)

| Phone dashboard | Visit details | Sync center |
| --- | --- | --- |
| ![Dashboard](preview.png) | ![Details](details.png) | ![Sync center](sync-center.png) |

## Scope of evidence

- Native integration recreates application state and the database connection; it does not automate an OS kill.
- No real HTTP endpoint, background scheduler, physical Android/iPhone test, or store release is claimed.
- No screen-reader audit or large-dataset benchmark is claimed.
- App signing and external publication remain separate from local verification.
