---
id: "FIX.892"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
blocked_on: ""
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/rock-climbs-0101"
worktree: "mume3d-bf-1983"
stage_note: "Brief o10-rock: own pieces from installed models, the user sees a sheet first"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1983", "branch": "fix/rock-climbs-0101", "started": "2026-12-31T21:44:29Z"}
---

# FIX.892 — A rock's top stacked over its foot draws no rock: the cell's land should rise from the foot to the top (22650, 17792; FIX.568 follow-up)
## Goal and scope

Found from FIX.568's development pictures on main after bake1204 (storage/dev-1204/fix568/, the laptop): 22650 On Top of the Huge Rock
still stands as a flat grey top in a ring of boulders, on land level with its surroundings. Its words: "The sides of the rock are sheer
except the western edge where descent seems possible." FIX.568's rule (bake/side_facts.py whole_sides(), landed in bake1204) does make
its side facts (north, east and south down, cliff), but the room is `stacked:9108` in heights.json: on storey 1 over its foot room 9108
(The Valley Edge) on the same cell, with no land of its own; no side of it is a land side, so no face is cut. The rock is drawn nowhere.

The class (heights.json on main, 2026-12-04): 63 rooms stacked over another, 50 outdoors, 6 named or worded "on top of" something. Two
are rocks: 22650 over 9108 (floors 16.17 over 11.94) and 17792 Peak of the Rock over 10287 At a Massive Rock (15.37 over 10.34). The other
four are tree tops (103783, 111306, 116049, 118068): a tree, not the land, and not this ticket.

Fact and owner: room.floor's land under a stacked room (no row yet; the story owns the floors, bake/story.py; the cell's land is the
planes stage's).

## Acceptance

- 22650 and 17792 read as a rock whose top is the room: its sheer sides faces, its descent walkable, the foot room at its bottom.
- A rule, not two rooms: every stacked outdoor room over its foot whose words put it on a rock.

## Decisions and evidence

- FIX.568's other two rooms: 110597 Atop a Stone Pile has its four sides' facts and the picture shows a face falling away east; heights.json
  records no side_facts for it, so the face is plausible, not proven to be the rule's. 109190 Bottom of a Cliffwall has no room of the
  world's land in heights.json (a local space): outside FIX.568's rule.
- FIX.568's cause (2) (boulder groups on every mountain room, summits too) and the boulders' look are the user's call at the acceptance.

## Handoff / resume

Updated: 2026-12-04 (UI Fixes)
Commit: none (record only)
Implemented: nothing
Next action: the user's answer at the acceptance, then a design (Fable if the answer leaves it open).
Blockers / unverified: the user's answer

## Answer 2026-12-08

The question: Should a stacked outdoor room "on top of" a rock make its cell's land rise from the foot to the top, a tor: the foot room keeps its floor at the bottom, the land of that one cell rises to the top room's floor, with cliff faces on the sides the words call sheer and the descent where they say it is (22650: the west)? The alternative is a rock model standing on the foot's cell, its top at the room's floor. No code until the answer (the coordinator, 2026-12-04).

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Lets go for the model, i think. It feels like our terrain mechanics here are too brittle

## Coordinator's decision 2026-12-12

The user handed the call to the coordinator ("YOU DECIDE", 2026-12-12) and had already leaned to the model on 2026-12-08 ("Lets go for the model, i think. It feels like our terrain mechanics here are too brittle"). Decision: a rock model, not a raised cell. A placed rock (reuse first, else a model request row) stands on the foot room's cell, its top at the stacked room's floor; the sheer sides are the model's, the descent side (22650: west) gets the model's walkable slope. The rule covers every stacked outdoor room whose words put it on a rock (22650 over 9108, 17792 over 10287); tree tops stay out. No change to the planes stage. Next: the place-assets owner picks or requests the rock model.

## Validation

Named checks: a new test: test_stacked_rock_top.py (to be written by the fix: a stacked outdoor room over its foot whose words put it on a rock gets sheer faces, the land rising from foot to top).

## Capture

Capture rooms: 22650, 17792
Look from the south at the sheer sides of the rock, and from the west at the descent.
## State 2026-12-17 (old bugs batch 19)

Still open on main 5db47d5c9: heights.json (world pack) records 22650 {storey 1, stacked:9108, fact_words n/e/s cliff} and 17792
{storey 1, stacked:10287}; no rock model, hand spec or rule names FIX.892 (bake, src, data/overlays, tools/place_by_hand). The
coordinator's decision of 2026-12-12 stands: a rock model on the foot's cell, its top at the stacked room's floor (22650: 4.2
over 9108's floor, a quarter-cell top at 478.25,-66.75 by MAPEDIT.1014's hand spec; 17792: 5.0 over 10287), sheer sides, a
walkable descent where the words put it (22650: west). Reuse checked: no installed model has a flat walkable top with sheer
sides; `prop:rock-outcrop-rounded-flank` is a cave mouth's flank, not a tor. The request row `prop:outcrop-tor` (3-8 m,
requested, no picture batch yet) now names FIX.892 and these needs (docs/model-requests.md).
Next action: the outcrop-tor picture batch (skill indemma-picture-batches, then indemma-create-models), then the place-assets
owner stands it by one rule for every stacked outdoor room whose words put it on a rock (tree tops stay out); needs a bake.

## Map-edit package 2026-12-21

MAPEDIT.1334, 22650. The user, 2026-12-01: "just render an actual huge rock and place it in the north east corner of the room 9108 and the place this room on top of it, as special object?" That is a place for the rock as well as a shape: the north-east corner of 9108.

Capture lines: `rock:9108:orbit:50:0.4:26`

## Finding 2026-12-23 (Mapedits)

No land part to do: the decisions of 2026-12-11 and 2026-12-12 are a rock model, no change to the land. Waits on model prop:outcrop-tor.

## Note 2027-01-01

1 Jan 2027, fix/rock-climbs-b-0101 @ 993a06f9c1: the first rock stands by a rule as a model, its descent on the side the top room's words leave open, and dressing, people and floor spots of the foot room keep clear of it (what is baked into the foot room's tile only after the next bake). The second rock is left out on purpose: its top room fills a whole cell, so the rock would be about 18.7 units wide in a cell of 16. It needs a hand size of half a cell for the top room and a bake. Decided by Bugfixing, not by the user. Engine run and pictures are queued; the user looks before it lands.
