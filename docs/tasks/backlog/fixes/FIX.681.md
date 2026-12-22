---
id: "FIX.681"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---
# FIX.681 — place_by_hand: a spec naming a space with only remove+evidence replaces the space's whole record

## Problem

Package s1128d (2026-11-28) failed its gate: big_places_smoke "Fornost is an instance: hidden". Cause (Cities Icons):
tools/place_by_hand/hand_mapedit.1107_fornost_west.json named space:fornost-erain with only a `remove` of four cellar rooms and
an `evidence` line. Applying the spec REPLACES the space's whole record in data/overlays/layout_hand.json, so Fornost Erain
kept only name/rooms/number: its display, front, frame, icon and town_gate were gone (it resolved "hidden"), and months of
the user's recorded evidence (FIX.78, FIX.135, MAPEDIT.34, FIX.308, MAPEDIT.607) were overwritten. The worker had
restored the record by hand, but the package re-applies changed specs with --force, so the loss came back.
Worked around on mapedit/fornost-west c2595d040 (the spec no longer names the city). The hazard stays for every spec.

## Wanted (root cause)

A spec's space line edits only the keys it names: `remove`/`add` change the room list, `evidence` is APPENDED to the
existing evidence (never replaces it), other keys are kept. Replacing a whole record needs an explicit flag. A check fails
an apply that drops a space's display/front or shortens its evidence. Test: a spec with only remove+evidence leaves every
other key and the old evidence intact.

## Decisions and evidence

User rules: never drop data (2026-11-12); root causes, not local fixes (2026-11-28).
Evidence: storage/packages/s1128d/land.log (attempt 3), Cities Icons' report 2026-11-28 ~15:10.

## Handoff / resume

Updated: 2026-11-28 CET
Commit: see the branch fix/681-space-lines-edit
Implemented: tools/place_by_hand.py: a spec's space line is merged over the held record (merged_space): `remove`/`add` and any key it names replace that key, `evidence` is appended ("; ", not twice if the line is already there), every other key stays; `"replace": true` on the line writes the record whole (and keep_dropped leaves it alone). refuse_lost_spaces() exits 1 naming the space when an apply, without `replace`, would drop a space's display/front or shorten its evidence (the layer is put back). Refusal rules (refuses, newer) judge the line as stated against the whole held record, as before. Documented in the tool's docstring and docs/manual/map-edits.md; tests in tests/test_place_by_hand.py (remove+evidence keeps keys and appends, re-apply no repeat, replace, the refusal).
Validation: unit tests green. Dry run over all 215 specs, `apply --force`, old (origin/main) against new, scratch copies, Godot probes stubbed (report: scratchpad fix681/dry-report.md): 44 spaces differ, none in rooms, all only by keys the old code dropped from own records (frame 27, parent 27, model 16, house_apart 14, house_model 14, icon 13, add 2, house_join 2); no evidence or value differs. Fornost Erain's old spec replayed: old 588 characters of evidence, new keeps 3709 and appends.
Next action: land with the next package; specs that state a key a hand later changed still overwrite that key (the spec names it).
Blockers / unverified: none

## Closed 2026-12-11 (Track C triage)

tools/place_by_hand.py merged_space() is on main (a spec's space line merges over the held record); tests.test_place_by_hand passes (41 tests). Tools-only (ADR 0222).
