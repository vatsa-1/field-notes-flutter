# Testing

## Local quality gate

```sh
./scripts/check.sh
```

This resolves the committed dependencies, checks formatting, runs analysis with strict casts/inference/raw types and fatal infos, executes unit/widget tests, and summarizes measured line coverage. The LCOV file is `coverage/lcov.info` (generated, ignored by Git). Coverage is a diagnostic, not a substitute for behavior assertions.

## Test map

| File | Behavior exercised |
| --- | --- |
| `test/unit/visit_domain_test.dart` | Input normalization/limits, storage compatibility, invalid data, calendar scopes, search/outcome composition, backoff cap, report scope |
| `test/unit/sync_service_test.dart` | Durable failure state, automatic/manual retries, no resend after acknowledgement, single worker, receipt idempotency, old pending records, disk close/reopen |
| `test/unit/failure_recovery_test.dart` | Read/write errors, lost local acknowledgement, timeout, retry during active request, teardown ordering |
| `test/unit/visits_controller_test.dart` | Load recovery, no upload after failed local save, filters and immutable list exposure |
| `test/widget/visit_flow_test.dart` | Narrow-phone validation/save flow backed by Sembast memory database |
| `test/widget/reviewer_flows_test.dart` | Failed save/retry, repeated taps, unsaved navigation, history/details, enlarged-text layout |
| `integration_test/offline_visit_test.dart` | Native path_provider + real disk DB + form; close/reopen storage and controller; then acknowledge pending record |

The native integration test uses a unique temporary subdirectory in app support and removes only its own test files. It recreates storage and application state; it does not claim to automate an OS process kill. Disk reopen is verified independently in the unit suite too.

```sh
flutter devices
flutter test integration_test/offline_visit_test.dart -d <native-device-id>
```

The integration test uses `dart:io` and runs on Android/iOS, not Flutter web. The browser smoke check is documented separately in `verification.md`.

## Build checks

```sh
flutter build web --no-web-resources-cdn
flutter build apk --debug
flutter build ios --simulator --no-codesign
```

Web renderer resources are bundled locally for the release preview. iOS simulator compilation does not require release signing. Android debug APKs are review artifacts, not store-signed releases.

The local/source-ZIP `.github/workflows/ci.yml` configures quality/web, Android, and iOS jobs on pushes and pull requests. Uploading this file is pending GitHub CLI `workflow` permission. Flutter is pinned to the locally verified version. CI needs package registry access and clean hosted runners; it has not run until a repository push triggers it.

## Remaining verification limits

No automated real HTTP backend, Android physical-device test, OS kill/background scheduling test, screen-reader audit, or multi-tab concurrency stress test is claimed. See the current run results in `verification.md`.

References: [Flutter integration tests](https://docs.flutter.dev/testing/integration-tests), [Flutter action](https://github.com/subosito/flutter-action).
