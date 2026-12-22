---
id: "FIX.1277"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "LauncherRun.notes keeps release notes after restart or offline check"}
topic_plan: "self"
fast_check: "tests/launcher_run_smoke.gd, tests/launcher_install_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
landed: "9c5f16425aa6 2026-12-19"
implementers: ["side-tickets-f34ea953"]
review: {"reviewer": "fresh reviewer ff23f5da (Antigravity subagent)", "day": "2026-12-19", "sha": "9c5f16425a", "verdict": "land", "check": ["launcher_run_smoke"], "source": "reviewer's own transcript, Antigravity session ff23f5da (verdict LAND at 9c5f16425a)", "landed": "9c5f16425aa6 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1277 — Launcher: release notes do not appear after restarting the launcher
## Goal and scope

Request: The user, 2026-12-19: "Launcher: release notes did not appear after restarting the launcher"
Outcome: Keep showing the installed/current release's "What's new" notes in the launcher after restarting the launcher (including after a self-restart following an update, or when reopening the launcher while already up to date), instead of clearing the panel to `"Release notes appear here once an update is checked."`.
Depends on: FEAT.558 (done)
Constraints: ADR 0296 (`release.notes`). Keep notes sourced from the signed manifest (`LauncherPlan.release_notes` / installed manifest), never an unsigned side fetch.

Fact and owner: release.notes (owner `tools/release/notes.py:problems`; launcher reads via `src/runtime/launcher/launcher_plan.gd:release_notes` and `src/runtime/launcher/launcher_run.gd:notes`).

## Acceptance

- When the launcher restarts after installing an update (or starts while already on the latest release) and checks the remote manifest, `LauncherRun.notes` carries the release's notes from `result.plan.release_notes` (or the installed manifest when offline) and `LauncherWindow` displays them in the "What's New" panel.
- When a release is offered (`Step.AVAILABLE`), downloading (`Step.FETCHING`), or already current (`Step.READY`), the notes panel shows the notes rather than the empty placeholder.
- When a check fails (`Step.FAILED`), the error message still takes precedence as before.

## Validation

- Fast: `tests/launcher_install_smoke.gd` — add a regression case where `result.pending` is false and `result.plan.fetches` is empty (up-to-date / post-restart check) and verify `LauncherRun.notes` keeps `result.plan.release_notes`.
- Deep: `tools/quick_gate.sh` and `tools/handover_check.sh` on the test machine.

## Decisions and evidence

- Root cause observed in `src/runtime/launcher/launcher_run.gd` lines 182-183: `var fetched: bool = result.plan != null and (result.pending or not result.plan.fetches.is_empty())` followed by `notes = result.plan.release_notes if fetched else ""`. After a launcher restart (once the update is already installed), `result.pending` is `false` and `result.plan.fetches` is empty, so `fetched` is `false` and `notes` is wiped to `""`.
- Also check whether the installed manifest preserves `notes` for offline starts when `result.plan` is null.

## Handoff / resume

Updated: 2026-12-19 00:46 CET
Commit: none (filed, ready for refinement/pickup)
Implemented: none
Validation: none
Next action: Fix `LauncherRun.notes` population in `src/runtime/launcher/launcher_run.gd` (and installed-manifest fallback if needed) with regression test in `tests/launcher_install_smoke.gd`.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at 9c5f16425a; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND. Original: status board, message 9d6edf668283, from side-tickets-f34ea953.

## Independent review 2026-12-19 · 9c5f16425a · fresh reviewer ff23f5da (Antigravity subagent)

- reviewer: fresh reviewer ff23f5da (Antigravity subagent)
- day: 2026-12-19
- sha: 9c5f16425a
- verdict: land
- check: launcher_run_smoke
- source: reviewer's own transcript, Antigravity session ff23f5da (verdict LAND at 9c5f16425a)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
