# Bingo Pro agent guidance

Read `docs/PROJECT_CONTEXT.md` before making any repository change.

## Documentation discipline

- Every change must update both `docs/PROJECT_CONTEXT.md` and `AGENTS.md` before handoff. This includes code, UI, behavior, architecture, schema, dependency, build/tooling, test, and documentation changes.
- Update `docs/PROJECT_CONTEXT.md` with the resulting product state, implementation facts, constraints, verification baseline, and known gaps affected by the change.
- Update `AGENTS.md` with any durable implementation, safety, platform, or verification guidance future agents need. Review and reconcile existing guidance even when the change does not introduce a new invariant.
- Integrate documentation into the relevant sections instead of adding a chronological change log. Both files must describe the current repository, not the history of how it arrived there.

## Product invariants

- Bingo Pro is offline-first. Do not add accounts, analytics, network font loading, or cloud dependencies without an explicit product decision.
- A project contains 1–18 numeric cards. Cards are optimized independently in groups of at most six because six cards are played together in one game.
- Never describe the optimizer as guaranteeing a win or making one valid card inherently luckier. It balances number frequency and reduces overlap/correlation across the active set.
- Standard 75-ball cards use B: 1–15, I: 16–30, N: 31–45, G: 46–60, O: 61–75, with a free center.
- Custom grids remain within 3×3–7×7. Column ranges must not overlap and must contain enough values for each card.
- Regeneration must preserve every locked card/cell, maintain valid column ranges, and produce unique full cards or return a clear conflict.
- The ordinary virtual card viewer is view-only and optimized for screen readability. Called-number tracking, chronological history, automatic card marking, and resumable sessions belong only to the explicit Play Set mode. Adding daub tracking to the ordinary viewer, caller integration, automatic number drawing, called-number history outside Play Set, or shared/resumable play beyond the existing local per-set session requires an explicit product decision.
- Puro-number highlighting in Play Set must use the dedicated `BingoPlayColors` theme extension rather than a generic Material color role. Its default is the accessible golden palette; alternate app themes may override the extension without changing picker logic.
- Print one optimizer set per page in a 2×3 portrait or 3×2 landscape grid. Exact print dimensions are authoritative; if six cards cannot fit, require explicit Auto-fit for that print job or revised settings.
- Preserve bundled font licenses and keep PDF rendering offline.

## Architecture boundaries

- `lib/domain`: Flutter-independent models, contracts, mask transforms, and coverage optimization.
- `lib/data`: Drift persistence and checksummed `.bingopro` archives.
- `lib/app`: dependency providers and editor state orchestration.
- `lib/features`: widgets and the Rules → Patterns → Style → Cards workflow. Cards owns generation, virtual viewing, regeneration locks, and print entry points.
- `lib/printing`: vector PDF construction and calibration output.
- UI code must call domain/data abstractions rather than duplicate generation, validation, persistence, or PDF rules.
- Screen-optimized virtual cards preserve authoritative values and identities, while the PDF preview remains authoritative for print appearance and exact dimensions.

When the Drift schema changes, increment `AppDatabase.schemaVersion`, add an explicit migration, and regenerate `lib/data/app_database.g.dart`. When the `.bingopro` payload changes incompatibly, increment and migrate the archive/project schema instead of silently accepting old data.

## Verification

Use the pinned Flutter version from `.fvmrc` (3.47.9). The repository-local SDK, when present, is `.tooling/flutter/bin/flutter.bat` and is intentionally ignored by Git.

Android release builds must use the dedicated release signing configuration. Keep `android/key.properties` and the corresponding keystore private and excluded from Git. Verify the APK signature and application ID before distribution, and preserve the release key for future updates.

Before handing off a behavioral change:

1. Run `flutter analyze --no-pub`.
2. Run the complete `flutter test --no-pub` suite.
3. For generator changes, cover fixed-seed reproducibility, validity, uniqueness, locks, score monotonicity, and the 18-card performance target.
4. For PDF/layout changes, test A4 and Letter geometry, exact sizing, pagination, fonts, and calibration output.
5. For persistence changes, test round trips, migrations, corruption, and future-version rejection.

On this Windows host, Flutter native-asset hooks can fail when the workspace path contains a space. Use a temporary drive alias for tests/builds and preserve the real test exit code:

```powershell
subst X: "D:\ChatGPT\Bingo Pro"
X:\.tooling\flutter\bin\flutter.bat test --no-pub
$testExit = $LASTEXITCODE
subst X: /D
exit $testExit
```

Do not delete or reset the global Android SDK to fix build issues. See the host-specific dependency/NDK notes in `docs/PROJECT_CONTEXT.md`.

