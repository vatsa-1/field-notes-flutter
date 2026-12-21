# Submission notes to review and adapt

These are draft factual descriptions, not an authorship declaration. No submission has been sent.

## What was built

Field Notes is an offline-first Flutter visit journal. It saves shop visits locally, shows today's visits and searchable history, and uses a persistent retry queue with an idempotent local sync stub. It includes sync diagnostics, visit details, filtered reports, tests, CI configuration, and architecture documentation.

## How the coding agent was used

Codex helped interpret the brief, implement and refactor the app, write tests, and verify builds. The refactor separated domain contracts, storage, sync/application logic, and presentation. Testing identified form lifecycle and retry-coordination issues that were corrected. Review and understand the implementation before using this description.

## What would change with more time

Replace the local stub with an authenticated HTTPS endpoint that enforces idempotency by visit ID, then add OS-managed background work and a separate attachment upload queue. The current demo does not provide remote backup or background execution guarantees.

## Before sharing

- Run the documented checks and review their actual results.
- Choose a public repository or working link and verify reviewer access.
- Read the implementation and adapt these statements to your own understanding.
- Make any required personal authorship declarations yourself.
