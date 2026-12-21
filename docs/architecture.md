# Architecture and decisions

## Dependency direction

```mermaid
flowchart TD
  App[App composition root] --> Data[Sembast repository and demo endpoint]
  App --> Controller[VisitsController]
  App --> Sync[SyncService]
  UI[Flutter screens and widgets] --> Controller
  Controller --> Contracts[Domain contracts and policies]
  Sync --> Contracts
  Data --> Contracts
```

`main.dart` only initializes Flutter. `AppDependencies` opens one database, wires implementations, and owns teardown. The app lifecycle pauses periodic work when backgrounded and resumes it on activation. Screens receive a controller or save callback; they do not instantiate workers or open databases.

The domain layer contains no Flutter or Sembast imports. `VisitRepository` and `VisitEndpoint` are boundaries for tests and future implementations. The data layer owns serialization. The application layer uses `ChangeNotifier` for observable state without adding a framework dependency for a single feature. Form-local text, validation, and navigation state stay in the form.

## Save invariant

1. Validate required shop/outcome and note limits in the form; domain creation also validates text constraints.
2. Generate one random 128-bit visit ID and a creation timestamp.
3. Persist the visit with no acknowledgement timestamp. This record is the outbox entry.
4. Only after the storage future succeeds does the form close and report success.
5. Trigger sync separately. A sync failure cannot undo the original save.

No UI action can submit twice while a save is in progress. On storage failure, text stays in the form and a retry is available. Back navigation asks before discarding unsaved input. There is no durable draft feature: a force-kill before saving can lose the unfinished form.

## Sync transitions

```mermaid
stateDiagram-v2
  [*] --> Pending: Local save committed
  Pending --> Sending: Due or manual retry
  Sending --> Synced: Endpoint acknowledged and local status saved
  Sending --> Pending: Error or timeout / persist retry schedule
  Synced --> [*]
```

`Sending` is ephemeral, not written to disk. A crash cannot strand a record in a permanent “syncing” state. Requests are serialized within this app instance. Automatic triggers share the active future; an explicit retry received during a request schedules one subsequent forced pass.

The timeout is ten seconds. Delays after failures are 5, 10, 20, 40, 80, 160, and then 300 seconds. A two-second foreground timer checks due records. Manual retry bypasses the due time; automatic retries respect it. Failure of one endpoint request does not block other queued records. A storage failure aborts that pass visibly and leaves pending records available for retry.

A timeout cannot necessarily cancel an underlying request. The server contract therefore requires idempotency by visit ID. The demo stores receipts in a separate keyed store; acceptance followed by a lost local acknowledgement is safely replayable. This is at-least-once delivery with an idempotent receiver, **not** a claim of distributed exactly-once delivery.

`close()` stops scheduling, waits for the active request/status update, and only then permits the database owner to close storage. Pausing the app stops future timer ticks but lets the active pass settle. The OS can suspend or kill the process; pending data recovers on reopening.

## Persistence and compatibility

Sembast was chosen for a small transactional local store with native and IndexedDB implementations. The filename/name remains `field_notes_v1.db` / `field_notes_v1`, the client store remains `visits`, and the receipt store remains `demo_server_receipts`. Refactoring did not rewrite existing data.

`VisitCodec` keeps the version-one fields: ID, shop, outcome, note, UTC creation/acknowledgement/next-attempt timestamps, failed-attempt count, and last error. Legacy absent attempt counts default to zero. Unrecognized outcomes or malformed records produce a visible load error rather than being silently discarded or reinterpreted. A future schema change needs an explicit migration and fixture tests.

UTC values are serialized; local calendar dates determine Today. History includes all records, and Pending includes every unsynced record regardless of date. Filtered reports use the same query as the screen.

## Deliberate tradeoffs

| Choice | Reason | Production follow-up |
| --- | --- | --- |
| ChangeNotifier + constructor injection | Small dependency surface, explicit ownership, easy fakes | Reconsider only as feature complexity grows |
| Local stub | Reproducible failures, no API keys, meets brief | Authenticated HTTP adapter and server idempotency contract |
| Full-list reads | Clear, sufficient for small take-home data | Indexed/paged queries, retention rules, performance tests |
| Fixed exponential backoff | Easy to demonstrate and test | Jitter and error-class-specific policy |
| Immutable saved visits | Avoids edit/upload conflict semantics | Explicit versioning if editing/deleting is added |
| Foreground worker | Honest mobile lifecycle scope | WorkManager/BGTaskScheduler with OS constraints |
| Plain-text clipboard report | No permissions or external transmission | File export/share with user-controlled destination |

The local stub is not a backup, and its switches are intentionally not persisted. The worker only coordinates a single app instance; multiple web tabs may issue duplicate requests, which the stub's ID-based upsert absorbs. Production multi-worker coordination would need leases or server-side conflict rules.

Reference APIs: [Sembast](https://pub.dev/packages/sembast), [Sembast Web](https://pub.dev/packages/sembast_web).
