---
id: "FIX.381"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.381 — Sides: no bake mouth recess or frame where an openings model stands
## Goal and scope

Where an openings model stands (CaveMouth, HillDoor: src/runtime/rooms/stand_in_openings.gd, cave_kit.gd), the bake lays no mouth
recess and no frame or lintel piece on that side (bake/side_pieces.py ~558: a FRAMED entrance of rock family adds a "recess" mouth).
Ownership: openings owns the model and its seat, P1.8 the land under it, sides lays no mouth piece there.

Area: bake/side_pieces.py, the openings' model table. Depends on: FEAT.67 P2.2 S2 (SideDraw draws opening sides). Owner: sides.

## Acceptance

- A side the openings place a model on has no "mouth", "frame" or "lintel" piece in side_pieces.bin; one rule says which sides those are,
  read by the bake and the client from the same data.
- No double mouth: a contract check over the map counts sides with both a model and bake mouth pieces: 0.

## Validation

`python3 -m unittest tests.test_side_pieces`; side_one_drawer_smoke once P2.2 S2 lands; shots of 112045, 9668, 110468.

## Decisions and evidence

- 2026-11-07 check: today nothing draws twice: SideDraw skips any side with an opening role (SidePieces.closed = 0), so the bake's mouth
  recess, frame and lintel are never drawn and only the client's model shows. The double draw starts when P2.2 S2 draws opening sides from
  the bake; this rule must land with or before S2.

- 2026-11-07, agreed with openings-models: the one source is the layout's portal list (MapLayout.portals_from(): look "model" and
  `dir`), which the bake reads from found.json `bake.spaces[*].portals`; no new table (the model's choice depends on words and land and
  stays the client's, EntranceModels). Files: openings own cave_mouth.gd, hill_door.gd, entrance_models.gd, model_footing.gd,
  portal_icon.gd's way-in and the leaf; sides own bake/side_*.py, side_draw.gd and build_side's opening course; P1.8 the land under it.

## Handoff / resume

Updated: 2026-11-07 CET
Commit: fix/381-no-mouth-under-model
Implemented: side_bodies.model_sides()/under_model(); side_pieces lays no frame, lintel or mouth on an entrance side a
way-in model stands on (counts `entrance_model`); the enclosure runs either side of the gap
Validation: tests.test_side_pieces (2 new) and test_side_compose OK on arch; no bake yet
Next action: land; then S2 (FEAT.67 P2.2) draws opening sides, where this keeps the model alone at the frame
Blockers / unverified: none

## Note 2026-11-17 (ticket housekeeping)

Possibly superseded by FEAT.224's decision of 2026-11-11 to drop the runtime model path: to confirm before closing. Status unchanged.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 3ac971af3 (2026-11-07) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: side_bodies model_sides/under_model in bake/edges; branch fix/381-no-mouth-under-model; side stage rewritten
