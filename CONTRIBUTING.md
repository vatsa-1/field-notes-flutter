# Development

Use Flutter 3.41.9 / Dart 3.11.5 and the committed `pubspec.lock`. Run `./scripts/check.sh` before proposing a change.

- Keep domain code free of Flutter, database, and platform dependencies.
- Wire concrete dependencies in `lib/app`; do not create database connections or sync workers in widgets.
- Add tests at the boundary affected by a change. Favor user-visible behavior and failure paths over tests that duplicate implementation details.
- Keep the original visit ID stable across retries. Never acknowledge before endpoint success.
- Treat a data-format change as a migration: preserve existing records and add a legacy fixture test.
- Do not log shop notes, include API keys, or commit signing material. Local SDK paths, caches, build outputs, and reference PDFs are ignored.
- Run the native integration test when changing persistence or platform behavior. Update `docs/verification.md` with measured results and concrete limits.

For a release, configure an application identifier and your own signing setup. The current Android configuration uses debug signing for local review; it is not a production release configuration.
