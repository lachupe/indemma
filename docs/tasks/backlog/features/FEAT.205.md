---
id: "FEAT.205"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.205 — Sides: a sides-only recheck of side_pieces and T0-T9 on the last trial's cached planes
## Goal and scope

A side-only failure (T0-T9 in side_pieces) should not cost a land bake. A recheck reruns side_compose, side_pieces.after_planes and the
T0-T9 checks on the last trial's cached planes and land (release-keep/trials/<trial>/land: edges.json.gz, heights.json, height_fine.bin,
sides.json), with the branch's bake code, in about a minute.

Area: tools/ (a small script), bake/side_pieces.py entry. Depends on: none. Owner: sides.

## Acceptance

- `tools/sides_recheck.sh --trial=DIR` prints the T0-T9 counts and examples and exits non-zero on a failure, writing nothing in the
  checkout or the trial dir (its output goes to scratch).
- It uses the same entry the bake uses (no second copy of the pass).

## Validation

Run on p18-trial-9's keep with and without found.json: the counts match the 2026-11-07 hand rerun (T7 0; T8 4 with, 1 without).

## Decisions and evidence

- 2026-11-07: done by hand for trial 9 (compose and pieces CLIs on release-keep/trials/p18-trial-9/land); it caught the found-places
  T8/T0 and cleared T7 in a few minutes, where a trial bake costs ~70 min of the exclusive lane.
- Caveat: the CLIs take floors from heights.json, so an in-bake ordering bug (as T7 was) does not show; the recheck says so in its output.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: none
Implemented: none
Validation: none
Next action: write the script
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
