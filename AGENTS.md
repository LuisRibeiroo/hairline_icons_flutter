# AGENTS.md

Guidance for AI agents and contributors working in this repository.

## What this is

A standalone Flutter package (`hairline_icons_flutter`) that ships Hairline Icons as
generated Dart path data rendered by a `CustomPainter`. It must stay app-agnostic:
depend only on `package:flutter/widgets.dart`, no design tokens, no Material, no assets.

## Layout

- `lib/hairline_icons_flutter.dart` — public API (exports `lib/src/`).
- `lib/catalog.dart` — opt-in map of every icon (defeats tree-shaking; galleries/tests only).
- `lib/src/*.g.dart` — **generated, never edit**. Source: `third_party/hairline-icons/`.
- `tool/generate.mjs` — SVG → Dart generator (`--check` fails on stale output).
- `tool/update_upstream.sh <ref>` — vendor a new upstream commit/tag and regenerate.
- `example/` — searchable gallery app.

## Commands

```bash
node tool/generate.mjs            # regenerate after touching third_party/ or tool/
node tool/generate.mjs --check
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
flutter pub publish --dry-run
```

## Rules

- Keep the published archive free of SVGs and tooling (`.pubignore`).
- Every public member has a doc comment (`public_member_api_docs` is on).
- Minimum supported Flutter is 3.32.0 (CI job `minimum-flutter`); don't use newer APIs
  without raising `environment.flutter` in `pubspec.yaml`.
- Release: bump `version` + `CHANGELOG.md` + README versioning table, push tag `vX.Y.Z`.
