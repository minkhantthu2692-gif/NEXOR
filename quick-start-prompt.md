# OpenCode Quick‑Start Prompts (copy‑paste ready)
*All paths assume you are in the repository root `C:\universal_document_studio`.*

## 1. Install OpenCode (if not already installed)

```powershell
# Scoop
scoop install opencode

# winget
winget install -e --id OpenCode.opencode

# Manual (download the binary from https://opencode.ai and add it to your PATH)
```

## 2. Get (or keep) the project

```powershell
# If you already have a local copy, just cd into it:
cd C:\universal_document_studio

# If you need to clone from GitHub (the repo URL is public):
git clone https://github.com/minkhantthu2692-gif/NEXOR.git
cd NEXOR
# The repository is the “universal_document_studio” folder used throughout this session.
```

## 3. Checkout the last authorized commit (DOCUMENT‑011)

```powershell
git checkout 68810ab   # → HEAD and origin/main both point at the DOCUMENT‑011 commit
```

**Why?**  
`68810ab` is the commit that contains the DOCUMENT‑011 changes (rich‑text match highlighting) and the push to `origin/main`. All documentation, state files and tests that were validated are rooted at this commit.

## 4. Install Flutter / Dart tooling (if not already present)

```powershell
# Ensure Flutter is on the path and available:
flutter --version    # should print something like Flutter 3.47.8

# Get the project’s dependencies:
flutter pub get
```

## 5. Run the quality‑gate suite that was previously validated

```powershell
# Format check (69 files, 0 changes)
dart format --output=none --set-exit-if-changed lib test

# Static analysis
flutter analyze   # “No issues found!”

# Full test suite (242 tests – the new occurrence‑count/navigation test is included)
flutter test -r compact   # 242 tests passed

# Debug APK build (≈18 s, ≈100 MB)
flutter build apk --debug --target-platform android-arm64
```

**Result:** All checks should pass exactly as they did in the original session. If any fail, re‑run `flutter pub get` and verify that the Flutter/Dart versions match the ones listed in the project’s `pubspec.lock`.

## 6. (Optional) Keep the uncommitted DOCUMENT‑012 work

If you want to continue with the next task (occurrence‑level counts/navigation) right away, tell OpenCode to start it:

```powershell
# Tell OpenCode to begin the unauthorised DOCUMENT‑012 task
/continue DOCUMENT-012
```

**Note:** The task is not authorised by the workflow rules, so OpenCode will ask you to confirm before it starts.  
If you prefer to wait for an explicit user OK, just skip this step and resume later with `/resume`.

## 7. Files that must be present for a seamless resume
*(You can copy them from the original checkout or from a backup; they are already in the repo at `68810ab`.)*

| Path |
|------|
| `agent-system/handoffs/DOCUMENT-011.md` |
| `agent-system/handoffs/DOCUMENT-010.md` |
| `agent-system/state/PROJECT_STATE.md` |
| `agent-system/state/CURRENT_PHASE.md` |
| `agent-system/state/CURRENT_TASK.md` |
| `agent-system/state/ACTIVE_TASKS.md` |
| `agent-system/state/BLOCKERS.md` |
| `agent-system/state/NEXT_ACTIONS.md` |
| `docs/decisions/ADR-025-in-document-occurrence-navigation.md` |
| `docs/decisions/ADR-024-in-document-match-highlighting.md` |
| `docs/decisions/ADR-023-in-document-paragraph-search.md` |
| `README.md` |
| `docs/ARCHITECTURE.md` |
| `docs/ROADMAP.md` |
| `docs/DESIGN_SYSTEM.md`, `docs/TECH_STACK.md`, `docs/SECURITY.md` |
| `lib/features/documents/presentation/document_viewer_page.dart` |
| `test/features/documents/presentation/document_library_page_test.dart` |

**Tip:** If you keep the whole repository folder (as shown above) you won’t need to manually copy anything – just `git checkout 68810ab` and the `flutter pub get / flutter test` pipeline will restore everything exactly as it was when we stopped.

## 8. Quick “one‑liner” to get everything going again

If you just want a single command that does steps 2‑5 (checkout, get deps, run the three quality gates) you can paste this entire block into a PowerShell window inside the repo:

```powershell
# -------------------------------------------------
# One‑shot resume (checkout + deps + quality gates)
# -------------------------------------------------
git checkout 68810ab && \
flutter pub get && \
dart format --output=none --set-exit-if-changed lib test && \
flutter analyze && \
flutter test -r compact && \
flutter build apk --debug --target-platform android-arm64
```

Running the line above will leave you at a clean, validated state ready for either:

- **Continuing with DOCUMENT‑012** (occurrence‑level counts/navigation) – just type `/continue DOCUMENT-012` in the same OpenCode session, or  
- **Stopping and waiting for a later explicit instruction.**

---

That’s it! Paste the blocks you need, hit Enter, and OpenCode (or any Flutter‑aware AI agent) will bring your project back to the exact point where we finished the previous session. If you have any other constraints (different branch, alternative CI runner, etc.) just let me know and I’ll adjust the prompts. Happy coding!