---
id: "FIX.851"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "1a58faa9d5db 2026-12-04"
proven: "f346b0811c88 2026-12-07 catacomb_entrance_smoke,cave_mouths_smoke,entrance_models_smoke,portal_icons_smoke,smial_roofs_smoke,space_model_smoke"
closed: "2026-12-08"
---

# FIX.851 — Model lines drawn nowhere: 5 census rooms and 7 hand places (entrance_models_smoke drawn check, FIX.797 H1)

## Shots proof handoff 2026-12-07

Proof route: `entrance_models_smoke` on landed main, with the drawn-nowhere result at 0. The shots session names this in `prove_by` in commit `381d5580d`; the coordinator should retain that field when integrating these notes.

For visual verification, prepare all twelve lines below from outside at eye height in daylight (hour 12.5), with the player in a neighbour room. The shots session judges the pictures.

| Line | Model named by the record |
|---|---|
| Farmhouse, room 110974 / mume:13532070 | House_Ruined |
| Watchtower, mume:14112993 | Tower_Small_Mannish |
| Old Tree, mume:14160215 | Single_Tree_Hollow_Old |
| Fortress, room 6561 / mume:1999421 | Numenorean_Tower_Ruined_Shell |
| Decaying Building, mume:591037 | Ruined_Stone_Cottage |
| space:dunlending-hut | Dunland_Round_House |
| space:inside-a-dobac-hold, front room 18170 | Dunland_Round_House |
| space:entrance-to-a-tunnel | Rock_Entrance_Free_Dark |
| space:in-a-small-encampment | Dunland_Palisade_Gate |
| space:savage-garden | Castle_Ruined_Broken_Road |
| space:the-dwarven-halls-of-the-blue-mountains | Blue_Mountains_Hold |
| space:the-old-castle | Overgrown_Watchtower |

For a gem-fronted place, use the gem/fallback decision already recorded below when judging what should stand. The old castle's question about its model remains unresolved by this list. The earlier three-room capture does not cover these twelve lines.

## Goal and scope

The first drawn check of the model lines (tests/entrance_models_smoke.gd drawn_checks(), FIX.797 H1) finds 12 lines whose model stands nowhere: 5 census room lines whose building MapRoof stands no model over (build_turf_model() adds nothing: mume:13532070 An Old Decaying Farmhouse House_Ruined, mume:14112993 Watchtower Tower_Small_Mannish, mume:14160215 Inside the Belly of an Old Tree Single_Tree_Hollow_Old, mume:1999421 Fortress Numenorean_Tower_Ruined_Shell, mume:591037 Decaying Building Ruined_Stone_Cottage) and 7 hand place lines whose world front draws no node with their file (space:dunlending-hut and space:inside-a-dobac-hold Dunland_Round_House, space:entrance-to-a-tunnel Rock_Entrance_Free_Dark, space:in-a-small-encampment Dunland_Palisade_Gate, space:savage-garden Castle_Ruined_Broken_Road, space:the-dwarven-halls-of-the-blue-mountains Blue_Mountains_Hold (drawn as a cave mouth with a frame), space:the-old-castle Overgrown_Watchtower; dunlending-hut and the-old-castle build no icon at all). The same before and after the census move.

Fact and owner: hand.model, building.census_model (drawn_check tests/entrance_models_smoke.gd)

## Acceptance

- Each line's model stands drawn (or the line goes, by the hand for the hand's); tests/drawn_models_ratchet.json falls to 0.

## Validation

entrance_models_smoke on the real map; look views of the 12.

## Decisions and evidence

Evidence: <storage>/houses-sides-1202/h1/drawn-nowhere.txt. ADR 0216: a hand model the rule cannot seat is moved and reported, never dropped.
- Causes (probe, 2026-12-04, storage/houses-sides-1202/fix851/FINDINGS.md): rooms: MapRoof.entrance() read the top storey's ways
  only (all five found no front: a hill, no model) and a building capped by a room not its own got no lid and so no model (three);
  places: BuildingFront.course_shown() erased the line's model (dobac hold, encampment), CaveMouth.front_shown() swapped it for a
  built cave mouth at a set-in way (the Blue Mountains hold), a hand's mouth model was drawn only in the knob look and unmarked
  (entrance to a tunnel), and a hand gem at the front draws the place alone (dunlending-hut, savage-garden, the-old-castle).
- Decided by Fable, 2026-12-04 (the user asleep): Q1 the gem wins and draws the place alone; the model line stays its fallback
  (GemStand.fronts() false stands it again), neither stood beside it nor stale; the drawn check passes a gem-fronted line when the
  gem's holder stands, and lists "place model superseded by its hand gem" where the line's file is neither the gem's piece nor a part
  (the-old-castle's Overgrown_Watchtower: a question for the user). Q2 a named house model stands over the building's own top-storey
  cells capped or not (`capped` withholds only the built lid), hides as the lid does with the capping rooms added, each such
  building reported; the door of a named model is looked for on every storey, else the first open side (reported).
- The user's rule (2026-12-02): "We should never drop hand crafted models, unless hand-dropped": a rule never erases a line's model.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none (filed from fix/chooser-types, FIX.797 H1)
Implemented: nothing yet
Validation: none yet
Next action: read why build_turf_model() refuses the 5 and why the 7 fronts build no model node
Blockers / unverified: none

Slice 2026-12-04 (fix/drawn-models-851, Blue Mountains): every cause removed at its source (Decisions above); the ratchet falls to 0 for
rooms and places. tests/entrance_models_smoke.gd drawn: 0 and 0 drawn nowhere (rooms hand 7 census 138, places hand 45 census 102); it
reports 4 rooms by a fallback (14112993 first open side; 14160215, 1999421, 591037 under rooms not their own) and 2 places whose gem draws
another file (savage-garden: the gem's Castle_Ruined_Broken_Road_Leaves.glb, the same castle; the-old-castle: Overgrown_Watchtower
not in its gem: a question for the user). Run alone and green: cave_mouths_smoke, smial_roofs_smoke, space_model_smoke,
catacomb_entrance_smoke. portal_icons_smoke fails two checks on main too (new_hobbit_hole's smial ground; four Shire places with a
house entrance model on a hobbit hole): not this branch's.
Next action: quick_gate when the Coordinator gives the turn; then PLEASE LAND.

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 110974 6561 18170 (FINDINGS.md: the farmhouse, the Fortress, the dobac hold's front)

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): unclear: only 3 of the 12 named lines are pictured, all at dusk or night and from inside the room. The pictures that exist: the dobac hold front 18170 draws the Dunland round house inside its palisade with a gate (18170-play-north x770-1100 y315-530). The Fortress 6561 shows ruined, ivy-covered crenellated walls (6561-close) but no tower shell standing over the room. The farmhouse 110974 is an open wooden room with a dark gabled shape beside it to the west (110974-close x0-330), and I cannot tell whether that shape is House_Ruined. The other 4 census rooms and 6 hand places have no pictures.
Missing view: Each of the 12 lines from outside at eye height in daylight (hour 12.5), player in a neighbour room: farmhouse 110974 (House_Ruined over the room), Fortress 6561 (Numenorean_Tower_Ruined_Shell), Watchtower 14112993, Old Tree 14160215, Decaying Building 591037, and the fronts of dunlending-hut, entrance-to-a-tunnel, in-a-small-encampment, savage-garden, dwarven-halls-of-the-blue-mountains and the-old-castle. Or prove with tests/entrance_models_smoke.gd drawn: 0
