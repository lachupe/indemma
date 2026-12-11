---
id: "FIX.1002"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "2d505ce0c5a1 2026-12-10"
stage: "shots"
branch: "feat/565-start-ladder"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1002 — The land bake stays off after two ceiling trips, across starts
## Goal and scope

FIX.996's bounded patch draw (branch `claude/fix-996-patch-draw-bounded-09038f`, being landed) stops the land bake when two
passes of the smallest tile in a row take over 250 ms of GPU time, or one takes over 1,000 ms (`BUDGET_CEILING_MS` and
`BUDGET_HARD_MS` in `src/runtime/world/land_bake.gd`). The land then draws live for the rest of the session, as with Graphics >
Land detail off. Nothing is kept across starts, so on a machine that cannot hold the bake every start tries it again and trips
again.

Wanted (the landing coordinator, 2026-12-08): after two such trips on consecutive starts the land bake stays off until the player
changes Graphics > Land detail, or the adapter or renderer changes, as the shader warm-up does ("tried again (off after 2)",
`shader_warmup.gd`, which keeps its deaths per adapter and driver).

The record across starts is the safe-start record of FEAT.556, not a second marker file. On main FEAT.556's piece 2 has landed:
`SafeStart` (`src/runtime/render/safe_start.gd`) keeps its step in the `[indemma]` section of the game's user renderer file
(`safe_start_step`, read through `RendererChoice`), and the start-wide sentinel `user://warm_up.pending`. This ticket's trip
count (per adapter and renderer) is one more key written through the same `[indemma]` section and the same writer, and the
land bake's start reads it there. FEAT.556 itself is still open (stage gate; its launcher panel is a later piece), so if its
record changes shape before this is built, this ticket follows it; it adds no file.

The decision is a pure function: given the recorded trips, the adapter and renderer, the Land detail setting and what the last
fill did, it returns whether the bake may run and the new record. A trip counts for the adapter and renderer it happened on; two
consecutive trips switch the bake off; a clean fill resets the count; a changed Land detail or a changed adapter or renderer
clears it. When the bake stays off, one log line says so and says how to turn it on again.

Fact and owner: the safe-start record is owned by row `start.safe_step` (owner `src/runtime/render/safe_start.gd:next_step`);
`tools/facts.py who warm` and `who start` name no row for a land-bake trip record or for the bake's off state, so none exists
for it. New: add the row (the land bake's allowed-this-start verdict, owner the new function) in the same branch, keeping the
count in `SafeStart`'s record and no second store.

## Acceptance

- A rule test on the pure decision: trips counted per adapter and renderer; two consecutive trips turn the bake off; a clean fill
  resets the count; a changed Land detail setting, adapter or renderer clears it.
- One log line when the bake stays off, saying how to turn it on again.
- No new file: the count lives in the safe-start record; the safe start's own steps (`start.safe_step`) behave as before.

## Validation

The rule test of the pure decision and `tests/safe_start_smoke.gd` still green; `tools/quick_gate.sh`. Two real starts on a
machine that trips are not possible on the Linux test machine: the Mac of FIX.996 is the proof, asked of the tester. NO SLOT is
incomplete, never a pass.

## Decisions and evidence

- Filed 2026-12-08 at the landing coordinator's wish, from the land study's piece 1 (FIX.996; PERF.15, "Refined 2026-12-08").
- Depends on: FIX.996's branch landing first (it adds the ceilings and the live fall-back this ticket remembers). Related:
  FEAT.556 (the safe-start record), PERF.61.
- Runtime change, built in the land study's build plan, so owned by Land build.
- Carried by FEAT.565's branch (feat/565-start-ladder, 2026-12-09): the safe-start record changed shape there (one start
  record, `user://start_record.json`, owner `StartLadder`), and this ticket follows it, as written above. Decided by Fable,
  2026-12-09:
  - the pure decision is `StartLadder.land_verdict(land, adapter, renderer, detail)` with `land_after()`; fact row
    `start.land_bake_allowed`; the count is the record's `land` field (adapter, renderer, Land detail, trips);
  - "consecutive starts" means no clean fill between them: a start's trips count once, a start that neither fills nor
    trips leaves the count, a clean first fill resets it;
  - a changed Land detail (also through Off), adapter or renderer clears the count, in the record too;
  - when the bake stays off it is not made at all (as Land detail off) and `LandBake: off: ...` says how to turn it on.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: carried by branch feat/565-start-ladder (FEAT.565), not landed; no Fixes trailer yet
Implemented: the pure decision and its record field in `StartLadder`; `LandBake` asks it where it makes the bake, counts a
stop at the ceiling and resets on its first clean fill; the log line
Validation: passed `tests/run_all.sh --jobs=1 start_ladder_smoke` (check_land_rule, check_land_record). NOT run:
`tools/quick_gate.sh`; two real starts on a machine that trips (the Mac of FIX.996, asked of the tester)
Next action: lands with FEAT.565
Blockers / unverified: the Mac

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (2d505ce0c5 2026-12-09 feat/565-start-ladder: ready for its gate on main 4e46ae11b5); not re-verified by picture.
