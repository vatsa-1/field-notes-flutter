# Field Notes

**A visit journal that works before the network does.** Built in Flutter for field agents visiting small shops. Log a visit, keep it on the device, and retry sync without losing the original record.

This is a reviewable take-home implementation, not a production backend. **“Synced” means acknowledged by a local demo stub.** No credentials or external services are needed.

![Field Notes desktop preview](docs/preview-desktop.png)

## Run in one command

Install Flutter **3.41.9 / Dart 3.11.5** (the verified toolchain), start an Android emulator or iOS simulator, then run:

```sh
flutter run
```

Flutter resolves dependencies automatically. Android needs its SDK and JDK 17; iOS needs macOS, Xcode, and CocoaPods. Physical iPhones need your own signing team. The project does not include personal signing credentials.

For a browser preview:

```sh
flutter run -d chrome --web-port 8765
```

Use the same browser origin/port to retain IndexedDB data. The native mobile app is the intended offline experience; the web preview is not an offline-installable PWA.

## What is included

| Core requirement | Implementation |
| --- | --- |
| Log a visit | Shop, outcome, optional note; validation; duplicate-submit guard; unsaved-change confirmation |
| Today's visits | Local calendar date, counters, visible per-visit sync status |
| Persistence after restart | Sembast file on mobile; IndexedDB for the web preview |
| Sync and retry | Durable outbox, bounded exponential backoff, timeout, single worker, manual retry, stable idempotency key |
| Tests | Domain, repository, controller, failure recovery, widget, and native integration checks |

Additional reviewer-friendly features:

- **History and pending scopes:** older visits remain inspectable; the pending queue spans every day.
- **Search and outcome filters:** search shop names or notes and combine filters.
- **Visit details:** complete note, timestamps, failed-attempt count, next retry, error, and stable ID.
- **Sync center:** queue count, last acknowledgement, offline simulation, and one-shot failure.
- **Copy report:** a plain-text report of exactly the filtered visits, copied locally to the clipboard.
- **Accessible, responsive UI:** labeled inputs, text statuses alongside icons, scrollable forms/sheets, and a large-text layout test.

Photo attachments and video recording are deliberately outside this version's scope.

## Review in five minutes

1. Open **Sync center** (sliders icon) and enable **Simulate offline**.
2. Log a visit. It appears immediately after its local write completes; sync will fail while offline simulation is enabled.
3. Close and reopen the app. The saved visit remains. Demo switches reset on launch, so it may sync immediately; use the automated disk-reopen test to inspect persisted retry metadata deterministically.
4. Disable offline simulation without restarting, or tap **Retry now**. The visit becomes **Synced** after acknowledgement.
5. Select **History**, search a shop or note, filter its outcome, and tap its card to inspect the record.
6. Use **Fail the next sync request**, then save another visit. The failure is visible and retries automatically.

See the full [reviewer walkthrough](docs/reviewer-guide.md), [architecture](docs/architecture.md), and [testing guide](docs/testing.md).

## Project structure

```text
lib/
  main.dart                         # Flutter entry point only
  app/                              # Dependency wiring, startup, app lifecycle
  core/
    theme/                          # Shared design tokens and Material theme
    formatting/                     # Local date/time labels
    widgets/                        # Reusable state/error presentation
  features/visits/
    domain/                         # Entity, validation, query, retry policy, contracts
    data/                           # Sembast implementation, codec, demo endpoint
    application/                    # Sync worker, screen controller, report generation
    presentation/                   # Two screens and focused view components
integration_test/                   # Native device storage + UI smoke test
scripts/                            # Repeatable checks and coverage summary
.github/workflows/                  # Local/ZIP CI configuration; upload pending permission
```

There is no service locator, generated state framework, or widget-owned database. Dependencies are explicit; application logic can be tested with small fakes. The original database names and record fields are preserved across this refactor.

## Verify

```sh
./scripts/check.sh
flutter build web --no-web-resources-cdn
flutter build apk --debug
flutter build ios --simulator --no-codesign
# With a running native emulator/simulator:
flutter test integration_test/offline_visit_test.dart -d <device-id>
```

The check script runs format verification, strict analysis, tests, and a coverage summary. The CI workflow is included in the source ZIP and local project, but its GitHub upload is pending the CLI login’s `workflow` permission. Hosted CI has not run. See [verification results](docs/verification.md) for what was actually executed locally.

To create a source-only reviewer archive (excluding caches, machine paths, and build outputs):

```sh
python3 scripts/package_source.py
```

## Design and limits

A saved visit *is* its outbox record, avoiding a separate save/enqueue gap. A stable visit ID is reused on every request. The stub upserts its receipt by that ID, so replay after an interrupted acknowledgement does not create another receipt. Failed-attempt count and next-attempt time are persisted. Synced visits are not resent.

The worker runs while the app is active and resumes on reopening. It does not implement OS background scheduling. The stub is local, so airplane mode does not affect it; use the demo switch. Clearing app/browser storage or uninstalling removes records. The local store is not a remote backup. Very large datasets would need paging and indexed queries; this demo loads visits into memory.

The next production step is an authenticated HTTPS endpoint with server-enforced idempotency. Subsequent work: OS-managed background sync, transient/permanent error classification and jitter, migrations, encrypted storage where required, export/backup, and a separate attachment upload queue. See [decisions and tradeoffs](docs/architecture.md).

## Agent use

Codex read the brief, implemented and refactored the app, added tests and documentation, and ran local checks. Verification caught form-field lifecycle and retry-coordination issues; both were corrected and covered by tests. Review the code and the [submission notes](docs/submission-notes.md) before describing it as your own work.
