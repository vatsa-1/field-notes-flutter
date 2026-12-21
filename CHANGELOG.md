# Changelog

## 1.1.0 — Interview review edition

- Reorganized into app/core and a visits feature with domain, data, application, and presentation layers.
- Added searchable history, outcome filters, record details, sync center, and filtered clipboard reports.
- Preserved existing database names and visit fields.
- Queued manual retries arriving during active sync; introduced a testable retry policy and request timeout.
- Centralized lifecycle and database ownership with ordered worker teardown.
- Added storage-failure, timeout, validation, history, accessibility-layout, and native integration checks.
- Added strict analysis, a repeatable check script, CI build jobs, and reviewer/architecture documentation.

## 1.0.0 — Core take-home

- Two-screen visit logging, local persistence, local-stub sync and retry, and initial tests.
