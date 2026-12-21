# Reviewer walkthrough

## Quick start

Run `flutter run` with a native simulator/emulator already open. Use `flutter run -d chrome --web-port 8765` for a browser preview. Start with no sample records: the app never seeds production-looking data automatically.

## Core acceptance checks

| Action | Expected result |
| --- | --- |
| Save an empty form | Required shop/outcome errors; no record |
| Enter a shop/outcome/note, then save | Confirmation only after local write; one new visit |
| Tap Save repeatedly | A single in-progress write and a single visit |
| Press Back with unsaved input | Keep editing / Discard dialog |
| Enable offline simulation; save | Record remains local with a visible retry state |
| Close/reopen after a successful local save | Record and note persist; stub switches reset |
| Disable simulation or retry manually | Endpoint acknowledgement changes status to Synced |
| Fail next request; save | Visible failed attempt followed by automatic recovery |
| Tap a visit | Full note, ID, timestamps, attempt count, and next due time |
| Use Pending | Every queued visit, including earlier days |
| Use History | Both earlier and today's records, newest first |
| Search shop/note and filter outcome | Conditions compose; empty search has a clear state |
| Copy report | Only currently filtered records are copied to the clipboard |

For older-day behavior, see the deterministic query/controller tests rather than changing the device clock. For storage-full and timeout behavior, use the failure tests rather than filling the user's disk.

## Code reading order

1. `lib/features/visits/domain/visit.dart` — immutable record and text validation.
2. `domain/visit_repository.dart`, `domain/visit_endpoint.dart` — contracts.
3. `data/sembast_visit_repository.dart` — local save is the outbox.
4. `application/sync_service.dart` — serialization, acknowledgement, failure/retry, teardown.
5. `application/visits_controller.dart` — state/query/actions, no BuildContext.
6. `app/app_dependencies.dart` — concrete wiring and ownership.
7. `test/unit/failure_recovery_test.dart` — intentionally adverse conditions.

## Useful interview discussion points

- Why a single local record avoids a save/enqueue consistency gap.
- Why an acknowledged request can still be retried after a crash.
- Why request timeout and cancellation are different.
- Why foreground lifecycle handling is not background scheduling.
- Why a connectivity indicator cannot prove endpoint reachability.
- Why edits would need conflict/version semantics, and are excluded here.
- Why tests use injected clocks and repository contracts instead of UI sleeps where possible.

## Handoff boundaries

The project source is published at https://github.com/vatsa-1/field-notes-flutter. It has not been submitted to the hiring dashboard. The CI workflow remains in the local project/source ZIP pending GitHub `workflow` permission. Signing a release and making authorship declarations are separate actions. Optional photo attachments and screen recordings are not included. Review `verification.md` for actual results rather than assuming every configured CI job has run.
