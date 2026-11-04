#!/usr/bin/env bash
# QuaX Halftone: remote APK build on a Limrun Gradle sandbox (x86_64 Linux, mise-managed tools).
# Usage (from the repo root): npx -y lim gradle run -- bash tool/limrun_build.sh [release|debug]
set -euo pipefail
MODE="${1:-release}"
cd "$(dirname "$0")/.."
eval "$(mise activate bash --shims 2>/dev/null)" || true
mise install
export PATH="$(mise where flutter)/bin:$(mise where java)/bin:$PATH"
export JAVA_HOME="$(mise where java)"
flutter config --no-analytics >/dev/null 2>&1 || true
flutter config --jdk-dir "$JAVA_HOME" >/dev/null
flutter --version
flutter pub get
dart run dart_pubspec_licenses:generate
dart run intl_utils:generate
dart run flutter_iconpicker:generate_packs --packs material
flutter build apk --"$MODE" --no-tree-shake-icons  # same flag as upstream CI (flutter_iconpicker)
ls -la build/app/outputs/flutter-apk/
