---
id: "BAKE.132"
kind: "bake"
status: "done"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.607"]
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.132 — Build area masks from MMapper without the Pandora map (1m)
## Goal and scope

The user, 2026-12-13: "Why is anyone still using pandora results? All it should have been - layout, imported as some hints converted in a sort of hand layer, which is overridden by real hand layout."

`MapOverlay.DEFAULTS` puts `pandora_seed.json` before readings and hand layout. Keep that hint layer and
hand precedence (ADR 0020). `bake/land/knowledge.py` already excludes facts sourced from Pandora.
In `bake/inputs/pandora_match.py`, `Areas.mask()` already traverses MMapper using
`data/world/pandora_areas.json`. The border also comes from MMapper. Step 1m (5.1 s cold) still loads the Pandora
map for pairing, confidence thresholds and cross-map checks. Remove that dependency for FEAT.586.

## Acceptance

- Retain tag 1m and rename the step for area masks. Produce keyed area pieces from MMapper and the area
  definitions alone. Preserve anchors, ways in, stopping rules, explicit room lists, borders, draft policy
  and the shared `exit_rule.is_exit` graph rule. Keep the traversal coverage from BAKE.140. Reject empty
  non-draft masks, missing rooms, invalid anchor exits and unreachable check targets. Retire Pandora-specific checks.
- Use the existing MMapper reader (`bake/inputs/pandora_survey.py`) and key owner (`bake/shared/keys.py`)
  without importing the matcher. Redirect its callers, including ingest and preflight. Keep deliberate
  seed regeneration separate from the bake.
- Move terrain facts (1t), relief restamping (1r) and the land stages (5 and 7) to area pieces. Preserve
  map identity checks and invalidate affected areas on graph or definition edits. Update the recipe, release,
  baseline, quick-world runs, tools and manifest. Remove `pandora_match.json` as a handoff and release
  output. Remove the external map from `bake/bake_inputs.py`, `bake/needs.py` and
  `tools/world_bake.py`'s manifest arguments. No bake step opens or requires the Pandora map.
- Only final exporters write game binaries. Every non-draft area's mask and border must match the old
  result room by room on identical inputs, or each difference must be listed and accepted by the user.

## Validation

Set `work` to a prepared scratch run with the same MMapper ingest, earlier inputs and matching piece store.

```sh
python3 -m bake.step_folders try 1m --work="$work"
```

Compare against the previous matcher's result for the same MMapper revision and definitions. Run without
the Pandora map, check downstream facts, relief and land, and test a graph edit and a changed stop rule.
Use synthetic cases for the standing tests, including a hand layout overriding a seed.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

See [ADR 0020, Decision](../../../adr/archive/0020-pandora-layer-applied-and-done.md#decision) for the seed policy.
Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Commit: none
Implemented: nothing yet
Validation: none
Next action: in the conversion batch
Blockers / unverified: none

## Refresh 2026-12-22

Landed 2026-12-13: 5d2295a95b. Step 1m runs from bake/inputs/area_masks.py; "nothing yet" is older. It is part of every release bake since. Left: the shared proof of FEAT.586 (a bake without Godot): a cold bake compared, a one-room edit against a clean bake. Reviewed before landing (the record did not say so): merge, no blocker (<storage>/bake-split/neon/REVIEW-607-r4.md).

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
