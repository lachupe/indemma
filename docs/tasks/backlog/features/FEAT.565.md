---
id: "FEAT.565"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.565 — One start ladder: every risky stage of a start recorded before it runs, and a start after a death comes up safer
## Goal and scope

One owner writes the stage a start is entering (renderer up, warm-up pass, land variants compile, first patch draw,
first world frame, first minute) and "clean" at the end. The warm-up's pending file, the renderer's failed file and FEAT.472's
unclean-exit marker become stages of this record, not files of their own. A start that finds an unfinished ladder takes the
next safer setting for the stage that stopped (Minimum, then Mobile, then Compatibility) and says so on the start screen.

What exists (FEAT.556, landed): `SafeStart` (`src/runtime/render/safe_start.gd`) steps one setting safer after a start that
died, from the start-wide sentinel `user://warm_up.pending`; it does not know which stage died. FIX.1002 (the land bake stays
off after two trips across starts) wants one more key in the same record: build it as a stage of this ladder.

Fact and owner: `start.safe_step` (owner `src/runtime/render/safe_start.gd:next_step`); new: `start.stage_record`.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T1); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- A start killed in any stage comes up next time with a safer setting and one sentence naming the stage.
- Two starts never die in the same stage with the same settings.
- A clean start ends the row; the player's own later choice in the dialog is kept.
- The old pending and failed files are gone from the code; a check forbids writing them.

## Validation

Rule tests on the pure ladder function (every stage, every setting); a start killed by a test hook at each stage; quick gate. The Mac only confirms.

## Decisions and evidence

- Estimated at two sessions (the hardening session, 2026-12-08). Touches `shader_warmup.gd` and `safe_start.gd`: check the bug hunt's warm-up changes (FIX.1009) first.
- FEAT.567 (the start record) and FEAT.472 (the watchdog) build on this record.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: design the stage list against SafeStart and FIX.1009's warm stamp, then build
Blockers / unverified: none
