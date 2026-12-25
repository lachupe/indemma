---
id: "FEAT.669"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "StartupDetails highlights the running step, shows inline short description and hint per step, live counts, and upcoming steps below"}
topic_plan: "self"
fast_check: "tests/startup_monitor_smoke.gd, tests/startup_in_game_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["side-tickets-f34ea953"]
landed: "4d4a5b467a20 2026-12-19"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.669 — Improve startup details: highlight current step, inline short description and hint, live progress and next steps
## Goal and scope

Request: The user, 2026-12-19:
```
Improve the startup details:

Show steps, highlight the current step
Provide short description of explanation and a hit for each step in a smaller font next to it
Provide number running as it is right now.
But also have next steps below it.

Step A done is 10s
Step B doing 5/30
Step C ...
```

Outcome: Improve the `StartupDetails` window in `src/runtime/hud/loading_panel.gd` (backed by `StartupMonitor.STAGES` in `src/runtime/core/startup_monitor.gd`) so it clearly shows the full ordered progression of startup steps:
- **Show all steps in order** — completed steps above, the active/current step highlighted, and upcoming ("next") steps visible below it (e.g. `Step A done in 10 s`, `Step B doing 5 / 30`, `Step C ...`).
- **Highlight the current step** — visually distinguish the running step row (e.g. accent/highlight background or left bar + prominent text styling) so the eye lands on it immediately, rather than only tinting its right-aligned status label.
- **Short description & hint beside each step in a smaller font** — each step carries a concise short explanation and hint (e.g. "first start only", "cached after first run", "you can move during this") rendered in a smaller/dimmer font next to the step name (or inline beside it), instead of hiding a long paragraph beneath the row only when running/skipped/failed.
- **Live running numbers as today** — preserve the current live counters and timings (`10.0 s`, `5 / 30`, `1,200 / 21,000 rooms`, `...` / `waiting` for upcoming steps).
- **Upcoming steps below** — keep all remaining steps listed underneath the active step so the player sees what is still ahead.

Depends on: FEAT.472 / FEAT.620 (done)
Constraints: `docs/current/ui-style.md` (8.7, Compact window sizing and palette tokens via `HudStyle`), `WindowPlace.fit(details, &"compact")` / `details_corner()` so the window does not cover other HUD windows or overflow the screen height, and `tests/startup_monitor_smoke.gd` / `tests/startup_in_game_smoke.gd`.

Fact and owner: startup details UI (`src/runtime/hud/loading_panel.gd:build_details`, `add_row`, `refresh`; stage metadata in `src/runtime/core/startup_monitor.gd:STAGES`).

## Acceptance

- Opening `Details` on the startup loading bar displays all startup steps in order: completed steps with their elapsed time/result, the currently running step visibly highlighted, and upcoming steps listed below it.
- Each step shows a short description and hint in a smaller font next to the step name (not only a hidden paragraph on the active step).
- The running step continues to show its live progress numbers (`done / total` or elapsed seconds) as currently provided by `StartupMonitor.describe()`.
- The `StartupDetails` window fits cleanly on screen without clipping or pushing outside `WindowPlace` bounds (verified in an off-screen picture and `tests/startup_monitor_smoke.gd`).

## Validation

- Fast: `tests/startup_monitor_smoke.gd` and `tests/startup_in_game_smoke.gd` (verify row structure, current-step highlight state, short description/hint presence, and window bounds).
- Visual: off-screen capture of the `StartupDetails` window mid-load (showing done, highlighted running with `done/total`, and waiting steps below) for the user's acceptance.
- Deep: `tools/quick_gate.sh` and `tools/handover_check.sh` on the test machine.

## Decisions and evidence

- Current implementation in `src/runtime/hud/loading_panel.gd` (`build_details`, `add_row`, `refresh`): lists all stages under `Loading` and `Settling`, tints only the status label `&"title"` when running (no row highlight), and puts a long `explain` paragraph below the row that is hidden unless `state in ["running", "skipped", "failed"]`.
- `StartupMonitor.STAGES` (`src/runtime/core/startup_monitor.gd`) currently has `name`, `explain` (long multi-clause text), and optional `why`; adding a concise short description/hint per stage (or shortening/splitting `explain` into inline short summary + hint) will keep rows scannable without making the Compact window too tall or wide.

## Handoff / resume

Updated: 2026-12-19 00:58 CET
Commit: none (filed, ready for refinement/pickup)
Implemented: none
Validation: none
Next action: Refine exact wording of short description + hint per stage and row highlight styling, then implement in `src/runtime/core/startup_monitor.gd` and `src/runtime/hud/loading_panel.gd`.
Blockers / unverified: none

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-19. Handed over at 4d4a5b467a; the message names no separate SHA for the review. That is the landed commit. Verdict: LAND. Original: status board, message d7cbcaf7885e, from side-tickets-f34ea953.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
