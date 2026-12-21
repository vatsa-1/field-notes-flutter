#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")/.."
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
python3 scripts/coverage_summary.py
