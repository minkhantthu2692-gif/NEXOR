# Quality Gates

A task is not complete until applicable gates pass or failures are explicitly documented.

1. `dart format --output=none --set-exit-if-changed .`
2. `flutter analyze`
3. `flutter test`
4. Relevant integration/device tests when platform behavior changed.
5. Review task scope against diff.
6. Check for secrets and private files.
7. Update feature documentation and project state.
8. Produce handoff and stop.

Do not report unrun checks as passed. If Flutter SDK is unavailable, report that limitation and perform only checks that can genuinely be run.
