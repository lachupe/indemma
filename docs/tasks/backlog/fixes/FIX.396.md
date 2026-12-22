---
id: "FIX.396"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.396 — Dry-stone wall runs are plain box chains, not stacked stones: a real dry-stone run piece
## Goal and scope

After FIX.394 (0239093b1) dry-stone and ruin wall runs have weathered stone tones, but each run is still a chain of plain
`post` boxes (SideDraw's made-here box), so a field wall reads as a row of grey blocks, not stacked stones
(storage/p22-s31/shots-tints/wall-5490-south.png, gate-5490.png). Wanted: a real dry-stone run piece (a kit model or a
generated course of stones) drawn by SideDraw for `drystone_wall` / `ruined_wall` runs. A model needs a docs/model-requests.md
row and the user's word for Meshy credits (AGENTS: model process).

## Acceptance

- A dry-stone run reads as stacked, irregular stones at walking distance and from the orbit view; a ruined run has gaps and
  fallen stones; tones stay FIX.394's.
- One drawer: the boxes are replaced, not overlaid.

## Validation

Captures at 5490 (orbit 0, pitch 0.45 and 1.2) and one first-person field wall; side_draw_smoke; ClientDrawsEveryMesh.

## Decisions and evidence

- The user, 2026-11-08 13:15 (via the Discussions session): the bake builds the runs from small stones with seeded
  variation (generated course of stones); no Meshy model.

- Coordinator, 2026-11-08 10:35: "the runs are still plain long boxes, not stacked stones" (follow-up to FIX.394).
- The translucent polygons in wall-5490.png are the game's occluder fade of the large rock landmark north of 5490, with the
  orbit camera inside it (yaw 180); from yaw 0 (wall-5490-south.png) there are none, and hiding side rock pieces does not
  change them. Not a bug.

## Handoff / resume

Accepted 2026-11-09: the user looked at the gallery's "Fixes to confirm" (room 5490, the field wall) and said "Gallery looks great".

Landed on main 489fc8be1 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin)
Commit: none yet
Implemented: nothing
Validation: none
Next action: decide model vs generated course (user/coordinator); P2
Blockers / unverified: Meshy spend needs the user's word
