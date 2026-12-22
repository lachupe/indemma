---
id: "FIX.1262"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "ca868b8dcad1 2026-12-18"
implementers: ["Laptop performance and shader tracks (174c063e-383c-400e-b8fe-65f24f85a6a7)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "ca868b8dca", "verdict": "land", "check": ["start_screen_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "ca868b8dcad1 2026-12-18", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1262 — Start window: Play online and Play offline wait until loading has finished
## Goal and scope

Request: the user, 2026-12-18 on the laptop (PERF.153 run): "I probably clicked on play offline too early. May be we
shouldn't allow that?"; "It hid the dialogs, but showes nothing, not even the loading screen. For now - disable loging
in before loading is fully finished".
Outcome: Play online and Play offline (and Enter) are disabled while the start-up run is loading; they open when it has
settled, a failed load included. Nothing else on the start window changes.
Depends on: none.
Constraints: ADR 0404 amendment (the user: everything loaded before the player is let in); ADR 0419/0429 (shader hold,
hidden LET ME IN) unchanged.

Fact and owner: start-up state stays StartupMonitor (src/runtime/core/startup_monitor.gd, is_active()); the start
window only reads it (StartController.follow_loading).

## Acceptance

- During loading both start buttons are disabled and Enter does nothing; after the run settles both work.
- A failed load still opens them (the run settles on failure).

## Validation

tests/start_screen_smoke.gd: "while the world loads, Play online and Play offline wait", "once the world has loaded,
Play online and Play offline open" (53 checks pass on the edit machine). Live: the user's next laptop start.

## Decisions and evidence

Why clicking early showed nothing is not yet known; the run had no baked world in its worktree (overlay.var missing), so
that symptom may be the worktree's, not the game's. This ticket is the user's "for now".

## Handoff / resume

Updated: 2026-12-18 (Europe; laptop performance session)
Commit: fix/start-after-load-1218 @ ff17f4ed6c
Implemented: StartScreen.set_loading, StartController.follow_loading, smoke checks.
Validation: start_screen_smoke passed locally.
Next action: quick_gate --landing on the test machine, handover_check, PLEASE LAND.
Blockers / unverified: no live check yet.

## Independent review 2026-12-22 · ca868b8dca · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: ca868b8dca
- verdict: land
- check: start_screen_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
