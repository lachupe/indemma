---
id: "FIX.593"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.593 — Verifier red: Hand layers no longer hold: hand picks and positions lost, shipped spaces warn (big_places, local_spaces, hand_edits_hold, hand_lines_fresh, catacomb_entrance)
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

Every map load prints `15 hand positions no longer match (7 frame_rejected, 8 room_not_in_frame); 6 hand sizes name a space the room is not in` (8552: made in space:mountain-stream, now turned down).

- big_places_smoke: layout warnings `space:a-flooded-escape-tunnel: its way in (9096 east) leads into none of its rooms now; entered by 9181 down`, the same for space:a-space-in-the-ancient-broken-road-1 (119099 up) and space:dol-guldur (116022 north); `2 rooms in one cell (51, -87, 0): 110704, 110713`; `space:inside-a-small-village: its footprint (stated by hand) covers space:a-burnt-down-house's`; the hand's picks lost: the Blackened Outpost not the hand's portal, Rivendell's homes, the Northern Entrance's homes no miniature in it.
- local_spaces_smoke: the same warnings; `Every space drawn is entered from its anchor into its entrance: space:a-space-in-dunland-1`; the Small and Razed Village, the castle by the Old East Road (5047-5049), the Abandoned Hobbit Holes' instance, A Beautiful Valley's way into the tunnels.
- hand_edits_hold_smoke: `the hand's room Chamber of Lightning (110118) is a member of it (now in space:chamber-of-lightning)`, Abandoned Cottage (104542), Wagon Trail by a Way Station (113719); 15 hand positions newly lost (Mountain River 8552, Mountain Stream 8553, 8554, ...).
- hand_lines_fresh_smoke: `every shipped hand line stands in the frame it was made in: 21 do not`.
- catacomb_entrance_smoke: space:cellar-of-a-citadel is no longer entered down from 4574 with the catacomb, though layout_hand.json still names its stairwell_model; the anchor builds a stair/hole; 101155's catacomb ground.

Landing guess: rule spaces renamed or turned down (space:mountain-stream, space:chamber-of-lightning) without the hand layers following; c8c721012 brought 410 lines of found.json and heights_hand/instances_hand edits.

## Acceptance

- big_places_smoke, local_spaces_smoke, hand_edits_hold_smoke, hand_lines_fresh_smoke, catacomb_entrance_smoke green; no hand position or size warning at load.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

No single landing: seven causes, each found from the layers' history (fix/593-hand-holds, 2026-11-21).

1. Rules' spaces found later took rooms the hand had made its own. The found refresh of package m1119o (9110224f9) added
   space:fortress-in-the-plains (tower rule, 6 rooms, the same way in, 9096 east) inside MAPEDIT.1012's orc outpost
   instance (hand `rooms` under the flooded tunnel's id) and space:the-swanfleet (2 caves) inside the rooms MAPEDIT.414's
   Ruined Crypt `add`s. SpaceEntries.give_way() only let a rules' space give way to a hand space no rule found; now also
   to one whose rooms the hand lists under a rules' id (same door or four fifths shared), and a rules' space found only
   among the rooms a hand's line `add`s gives way to that space.
2. A hand front the map has only as a way out (Dol Guldur 116022 north, the broken road's 119099 up; the room inside leads
   back) found no room inside and warned. resolve_entry() now takes the member whose way back leads to the front room;
   the frame stays seeded as before, so the hand's places in it hold.
3. Forced spec applies in packages dropped older hand fields the spec did not state (keep_dropped() put back only the
   descriptive fields under --force): m1114p4c (58e88fa0e) took the catacomb `stairwell_model` from 4574's cellar,
   pack-1119 took space:a-space-in-dunland-1's `front` (entered from nowhere). place_by_hand.py now puts back every field
   a spec does not state, forced or not; the two specs state them again (hand_20261114_ruined_castles,
   hand_20261119_dunland_lodge), and the Chieftain's Lodge rules' miniature inside the village is turned down (MAPEDIT.324).
4. A spec's new space left the older hand lines of its rooms in their old frame: MAPEDIT.854's Rivendell legend homes
   (be3ec8de2) left 8 rooms' places made in Rivendell / the Northern Entrance (FIX.52, MAPEDIT.72). place_by_hand.py
   now takes those dead lines out when a spec's spaces take the rooms (probe `dead`), and guard() checks the spaces'
   rooms too; mapedit854 re-applied: 12 lines out.
5. MAPEDIT.322 (e32dc1cef) turned space:mountain-stream down; the Pandora seed's places of its 7 rooms in it were listed
   lost. A seed line in a frame turned down is answered by the turning down (RoomPositions.seed_answered()).
6. FIX.592 (6d439cfc2) split the tunnel off the bushes; the hand line keyed space:dense-tangled-bushes kept the tunnel's
   instance and removed all ten bush rooms ("no rooms"). Re-keyed (user's intent kept): the instance is
   space:dead-end-in-a-narrowing-tunnel, the bushes' rules space is turned down (spec hand_20261114_fornost_road).
7. The Razed Village's front draws nothing (MAPEDIT.1018) but still claimed the Small Village's cell: a way in drawn as
   nothing takes no footprint cells.

Test fixes: hand_edits_hold_smoke read `mume:<server id>` keys as map ids (the castle's mume:104542, The Castle Stables
11449, read as Abandoned Cottage 104542; 113719 likewise), which also hid real failures; a room of a space nested in
the hand's space counts as held. Stale pins removed (Principle 2), each overtaken by a newer user edit: local_spaces'
castle by the Old East Road as world rooms (MAPEDIT.685, 09df618c9), the Small Village's cell north left to the land
(MAPEDIT.1017, af84c7e9f), the Hidden Trail in the tunnels and its row (MAPEDIT.886, 2f9474051), A Beautiful Valley's
mouth cell (MAPEDIT.850, 2073e875d); big_places' outpost and caves one instance (MAPEDIT.1091, 9443e0980: the caves
an instance inside it), Magnolia's Resting Place a Rivendell room and the Chamber of Lightning a room of the Northern
Entrance's miniature (MAPEDIT.854/864, be3ec8de2: legend homes, the chamber's inside that miniature).

8. Narrow Pier 110713 stood on Shallow Shoreline 110704's own cell and storey (MAPEDIT.568, 4ce9c79e3: "2 rooms in one
   cell"). By its words ("standing high above its surface", its way down leads to 110704) it is now a storey over the
   shoreline (spec lhun_village_bridge); its way east to Broad Pier crosses a storey. The user's newer word (acceptance
   2026-11-20: "make the pier smaller, make it take like 0.5 southern part of the room") stays for MAPEDIT.568's redo.

Not this ticket: catacomb_entrance's 101155 ground layer (-1.39..1.14 over a slope) is the land, FIX.596.

Broken map edits of storage/acceptance/2026-11-20-0231.json this explains: MAPEDIT.1012 (9096 "still not a fortress": the
rules' tower miniature took the fortress out of the hand's instance; cause 1), MAPEDIT.324 (lodge "Both rooms are still a
miniature": the rules' house inside, and the front dropped; cause 3), MAPEDIT.996 (Dol Guldur: its way in warned, cause 2;
the rooms "miles apart" remain), MAPEDIT.568 (the pier's shared cell, cause 8; the smaller pier not), MAPEDIT.1017 (the village mark's
footprint warning, cause 7; the icon itself not). Each stays for its own picture (verify_tickets).

## Handoff / resume

Updated: 2026-11-21 CET
Commit: fix/593-hand-holds
Implemented: causes 1-8 above; specs re-applied (mapedit854, hand_20261114_ruined_castles, hand_20261114_fornost_road,
hand_20261119_dunland_lodge); found.json refreshed (tools/found_refresh.sh)
Validation: hand_edits_hold, hand_lines_fresh, found_fresh, found_equivalence, big_places, local_spaces green (quick_gate);
catacomb_entrance red only on 101155's land (FIX.596)
Next action: verify the pictures of MAPEDIT.1012, 324, 996, 1017 and 4574's catacomb
Blockers / unverified: MAPEDIT.568's smaller pier is its own redo

## Outcome

The hand layers hold again: no hand position or size warning at load (15 lost and 21 dead lines answered at their
source), the shipped spaces' way-in warnings gone, the catacomb back at 4574, Dunland entered from its anchor. Rules'
spaces give way to the hand's own rooms; forced applies no longer drop unstated hand fields; a spec's new space takes
its rooms' dead lines with it.

## 2026-11-22: catacomb_entrance_smoke's last red (fix/reds-b)

Still red at ef78fe98e on `101155: the catacomb's ground layer on the land, a little into it (-1.39..1.14)`: the room's head of the way
down (RoomWaysBuilder.head_model()) stood the ruin 6.4 wide at its tallest seat over a step of about 2 in the land at its back (5 x 5 land
reads: four rows 0.5..-0.1, the last -1.3..-2.1); its lean (at most Placement.MAX_LEAN) cannot follow a step. Fix: head_model() takes a seat
only where WayModel.even_under() holds (the land on 5 x 5 points within EVEN_MOST 0.6 of a plane no steeper than the lean), else the next
smaller or another seat. 101155 now 2.91 tall, its layer -0.59..0.01; the other ten unchanged (3.91). catacomb_entrance_smoke green on arch
(`tests/run_all.sh catacomb_entrance_smoke`). No bake needed.
